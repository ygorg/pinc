import os
import json
from subprocess import Popen, PIPE

from .utils import AnnPredModel, Ann, merge_sort


class Leia(AnnPredModel):
    """
    class of annotation advanced rule-based model
    extends AnnPredModel
    """
    command = ["node", os.path.join(os.path.dirname(__file__), 'scripts', "leia_detection.js")]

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

        all_acc = []

        category = 'fle'

        with Popen(Leia.command, stdin=PIPE, stdout=PIPE) as proc:
            stdout, stderr = proc.communicate((json.dumps(documents) + '\n').encode())
            if stderr:
                return []

        result = json.loads(stdout)
        for doc, res in zip(documents, result):
            acc = []
            for r in res:
                begin = r[1]
                end = r[1] + r[2]
                acc.append(Ann(
                    beg=begin,
                    end=end,
                    text=doc[begin:end],
                    metadata={'category': category}
                ))
            all_acc.append(merge_sort([acc]))
        return all_acc
