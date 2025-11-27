from itertools import zip_longest
from abc import ABC, abstractmethod

import spacy
import pandas as pd
from spacy.tokenizer import Tokenizer
from spacy.util import compile_infix_regex
from sklearn.metrics import classification_report


def change_tokenizer(nlp):
    """
    nlp : spacy model
    output : new Tokenizer more adjested to inclusive french
    """
    inf = list(nlp.Defaults.infixes)
    infixes = [x for x in inf if '-|–|—|--|---|——|~' not in x]
    infix_re = compile_infix_regex(infixes)
    return Tokenizer(nlp.vocab, prefix_search=nlp.tokenizer.prefix_search,
                     suffix_search=nlp.tokenizer.suffix_search,
                     infix_finditer=infix_re.finditer,
                     token_match=nlp.tokenizer.token_match,
                     rules=nlp.Defaults.tokenizer_exceptions)


def spacynlp(loadfrom: str):
    """
    loadfrom : name of the spacy model
    output : spacy model associated to loadfrom, adjusted to inclusive french
    """
    nlp = spacy.load(loadfrom)
    nlp.tokenizer = change_tokenizer(nlp)
    return nlp


def retokenization(doc):
    """
    doc : a spacy Document
    output : the same spaCy document but with every ')' token merged with the previous one if it contains '('
    """
    modif = False
    prec = None
    for tk in doc:
        if tk.text == ')' and prec is not None and '(' in prec.text:
            with doc.retokenize() as retokenizer:
                retokenizer.merge(doc[(tk.i - 1): (tk.i + 1)])
            modif = True
            break
        prec = tk

    if modif:
        return retokenization(doc)
    else:
        return doc


class Ann:
    """
    class representing an annotation in a document
    basically, an annotation is identified by two indexes : one marking where the annotation start (included), and the another one marking where it ends (excluded)
    """

    def __init__(self, beg: int, end: int, text=None, metadata={}):
        """
        beg : the index where the annotation starts in the document
        end : teh index where the annotation ends in the document (actually the first index after the annotation)
        text : the part of the document which is annotated
        metadata : a dict containing informations about the annotation
        """
        self.beg = beg
        self.end = end
        self.text = text
        self.metadata = metadata

    def __str__(self):
        return "[" + str(self.beg) + ":" + str(self.end) + "] -> " + ("?" if self.text is None else self.text) + ("" if self.metadata is None else " || " + str(self.metadata))

    def __repr__(self):
        return "[" + str(self.beg) + ":" + str(self.end) + "] -> " + ("?" if self.text is None else self.text) + ("" if self.metadata is None else " || " + str(self.metadata))

    def __contains__(self, a) -> bool:
        """
        a : can be either a Ann or a couple of indexes
        output : a boolean indicating if a is included within this annotation
        """
        if isinstance(a, Ann):
            indcpl = (a.beg, a.end)
        else:
            indcpl = a
        return self.beg <= indcpl[0] < self.end and self.beg < indcpl[1] <= self.end


class AnnPredModel(ABC):
    """
    Abstract class representing an annotation model
    """

    def __init__(self, nlpmodel="fr_core_news_sm", labelmethod='IO'):
        """
        nlpmodel : name of the nlp model used by the annotation model
        labelmethod : method of labeling, either 'IO' or 'IOB' ('IO' by default)
        """
        self.nlp = spacynlp(nlpmodel)
        self.labelmethod = labelmethod

    @abstractmethod
    def fit(self, x: list[str], y: list[list[Ann]]) -> None:
        """
        x : a list of documents
        y : a list of list of Ann
        the i-th element from y contains all the annotations in the i-th element if x
        """
        pass

    @abstractmethod
    def _predict(self, x: list[str]) -> list[list[Ann]]:
        """
        x : a list of documents
        output : a list of list of Ann
        the i-th element from the output contains all the annotations predicted in the i-th element if x
        """
        pass

    def predict(self, x: list[str]) -> list[list[Ann]]:
        if isinstance(x, str):
            return self._predict([x])[0]
        else:
            return self._predict(x)

    def nlp_model(self, text: str):
        doc = self.nlp(text)
        return retokenization(doc)

    def _sub_annotation_layout(self, text: str, anns: list[Ann], offset=40, iddoc=None) -> pd.DataFrame:
        """
        text : a document
        anns : a list of annotations in this document
        offset : number of chars to keep before and after the annotations in order to capture the context
        iddoc : the id of the document
        output : reshape the data (text and its annotations) in form of a DataFrame with the following columns : "iddoc", "context", "range", "text"
        """
        dfdict = {"iddoc": [], "context": [], "range": [], "text": [], "category": []}
        for ann in anns:
            dfdict["iddoc"].append(iddoc)
            if offset is None:
                beg = 0
                end = len(text)
            else:
                beg = max(ann.beg - offset, 0)
                end = min(ann.end + offset, len(text))
            dfdict["context"].append(text[beg:end])
            dfdict["text"].append(text[ann.beg: ann.end])
            dfdict["range"].append({'beg': ann.beg, 'end': ann.end})
            dfdict["category"].append(ann.metadata["category"]
                                      if "category" in ann.metadata else 'UNKNOWN')
        return pd.DataFrame(dfdict)

    def annotation_layout(self, texts: list[str], lanns: list[list[Ann]], offset=40, iddoc=[]) -> pd.DataFrame:
        """
        texts : a list of document
        lanns : a list of list of annotations (annotations from the i-th sublist are coming from the i-th element from texts)
        offset : number of chars to keep before and after the annotations in order to capture the context
        iddoc : a list contaning the id of the documents (must have the same length as texts and lanns)
        output : reshape the data (texts and their annotations) in form of a DataFrame with the following columns : "iddoc", "context", "range", "text" (annotations are not grouped by document)
        """
        acc = []
        for t, l, i in zip_longest(texts, lanns, iddoc):
            acc += self._sub_annotation_layout(
                t, l,
                offset=offset,
                iddoc=i
            )
        df = pd.DataFrame(acc, columns=["iddoc", "context", "range", "text", "category"])
        return df

    def _sub_shaping(self, text: str, anns: list[Ann], doc_id: int) -> pd.DataFrame:
        """
        text : a document
        anns : a list of annotations in this document
        output : reshape the data (text) in form of a DataFrame with the following columns : [texts, tokens, annotated, labels] . Each row corresponds to a token of the text
        """
        doc = self.nlp_model(text)
        # dfdict = {"text": [], "token": [], "annotated": [], "label": [], "category": []}
        acc = []
        for i, tk in enumerate(doc):
            indcpl = (tk.idx, tk.idx + len(tk.text))
            cpt = 0
            while cpt < len(anns) and indcpl not in anns[cpt]:
                cpt += 1
            b = cpt < len(anns)

            cat = anns[cpt].metadata["category"] if b and "category" in anns[cpt].metadata else []
            cat = ",".join(sorted(cat))

            if not b:
                label = 'O'
            elif self.labelmethod == 'IOB' and (i == 0 or (i > 0 and acc[-1][4] is False)):
                # If were at the first or the previous token was not annotated
                # This should not be like this ! It should be : if we begin a new annotation (if anns[..] is new??)
                label = 'B'
            else:
                label = 'I'
            # tmp = {'text': tk.text, 'token': tk, 'label': label, 'annotated': b, 'category': cat}
            # for k, v in tmp.items():
            #    dfdict[k].append(v)
            acc.append([doc_id, tk.text, label, f"{label}-{cat}", b, cat])
        return pd.DataFrame(acc, columns=['docid', 'text', 'label', 'label_fine', 'annotated', 'category'])

    def _shaping(self, texts: list[str], lanns: list[list[Ann]]) -> pd.DataFrame:
        """
        texts : a list of document
        lanns : a list of list of annotations (annotations from the i-th sublist are coming from the i-th element from texts)
        output : reshape the data (texts) in form of a DataFrame with the following columns : [texts, tokens, annotated, labels] . Each row corresponds to a token from one the text (token are not grouped by document)
        """
        # df = pd.DataFrame({"texts": [], "tokens": [], "annotateds": [],
        #                   "labels": [], "categories": []})
        return pd.concat([self._sub_shaping(t, l, i) for i, (t, l) in enumerate(zip(texts, lanns))])

    def metric(self, texts: list[str], obs: list[list[Ann]], pred: list[list[Ann]], fine: bool = False):
        """
        texts : a list of document
        obs : a list of list of annotations observed in the document (annotations from the i-th sublist are coming from the i-th element from texts)
        pred : a list of list of annotations predicted (annotations from the i-th sublist are coming from the i-th element from texts)
        """
        dfobs = self._shaping(texts, obs)
        dfpred = self._shaping(texts, pred)

        if fine:
            scores = classification_report(dfobs['label_fine'], dfpred['label_fine'], output_dict=True, zero_division=0)
        else:
            scores = classification_report(dfobs['label'], dfpred['label'], output_dict=True, zero_division=0)
        return scores
