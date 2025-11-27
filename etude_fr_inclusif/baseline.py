from etude_fr_inclusif.utils import AnnPredModel, Ann


class Baseline(AnnPredModel):
    """
    Always return empty annotations
    extends AnnPredModel
    """

    def __init__(self):
        super().__init__()

    def fit(self, x: list[str], y: list[list[Ann]]) -> None:
        pass

    def _predict(self, documents: list[str]) -> list[list[Ann]]:
        """
        documents: a list of documents
        output : a list of Ann (annotations in the document)
        """
        all_acc = [[]] * len(documents)
        return all_acc
