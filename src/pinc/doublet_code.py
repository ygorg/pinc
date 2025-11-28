import os
import json
from io import StringIO
from subprocess import Popen, PIPE

import pandas as pd

from .utils import AnnPredModel, Ann, merge_sort


class DoubletCode(AnnPredModel):
    """
    class of annotation advanced rule-based model
    extends AnnPredModel
    """
    command = ["Rscript", os.path.join(os.path.dirname(__file__), 'scripts', "doublets_code_detection.R")]

    def __init__(self):
        super().__init__()

    def fit(self, x: list[str], y: list[list[Ann]]) -> None:
        pass

    def _predict(self, documents: list[str]) -> list[list[Ann]]:
        """
        documente: a list of documents
        output : a list of Ann (annotations in the document)
        """
        assert all(len(d) > 1 for d in documents)

        all_acc = [[]] * len(documents)

        with Popen(DoubletCode.command, stdin=PIPE, stdout=PIPE, stderr=PIPE) as proc:
            stdout, stderr = proc.communicate((json.dumps(documents) + '\n').encode())
        if stderr and not stdout:
            raise RuntimeError("Error from R script:" + stderr.decode())
        tokens, result = stdout.decode().split("---\n")
        tokens = pd.read_csv(StringIO(tokens))
        result = pd.read_csv(StringIO(result))
        for i, sdf in result.groupby('docname'):
            acc = []
            doc_nb = int(i[4:]) - 1
            doc = documents[doc_nb]
            # for each doc
            ind2tok = tokens[tokens['docname'] == i].to_dict(orient='records')

            for j, m in sdf.iterrows():
                begin = ind2tok[m['from']]['start']
                end = ind2tok[m['to']]['end'] + 1
                category = 'fle' if m['proc'].startswith('fle') else 'coo'
                acc.append(Ann(
                    beg=begin,
                    end=end,
                    text=doc[begin:end],
                    metadata={'category': category, 'proc': m['proc']}
                ))
            all_acc[doc_nb] = merge_sort([acc])
        return all_acc
