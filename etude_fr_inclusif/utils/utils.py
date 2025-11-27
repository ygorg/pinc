import os

import pandas as pd

from .annotation import Ann


def get_fr_inclusif_data():
    """
    output : training data load from "corpus français inclusif" in form of : list[str], list[list[Ann]]
    """
    fp = os.path.join(
        os.path.dirname(os.path.abspath(__file__)),
        "..", "data", "fr_inclusif.csv"
    )
    df = pd.read_csv(fp)
    return [item for item in df["Text"]], [[Ann(item["beg"], item["end"], text=item["text"], metadata=item["metadata"]) for item in eval(jtem)] for jtem in df["Annotations"]]


def group(l, n):
    """
    l : list
    n : number
    output : list of every n-sized sublists of consecutive element from l
    """
    res = [[item] for item in l]
    for i in range(1, n):
        for ind in range(i, len(l)):
            res[ind - i].append(l[ind])
    return res


def sub_merge_sort(anns_a: list[Ann], anns_b: list[Ann]) -> list[Ann]:
    """
    anns_a, anns_b : lists of Ann
    output : merges and sorts the two lists
    (if an annotation from one list is included within a annotation coming from the other one, it is removed)
    """
    res_a = []
    res_b = []

    for ann_a in anns_a:
        sup = None
        for ann_b in anns_b:
            if ann_a in ann_b:
                sup = ann_b
        if sup is None:
            res_a.append(ann_a)
        else:
            if "category" in sup.metadata and "category" in ann_a.metadata:
                sup.metadata["category"] += ann_a.metadata["category"]

    for ann_b in anns_b:
        sup = None
        for ann_a in res_a:
            if ann_b in ann_a:
                sup = ann_a
        if sup is None:
            res_b.append(ann_b)
        else:
            if "category" in ann_b.metadata:
                if "category" not in sup.metadata:
                    sup.metadata["category"] = []
                sup.metadata["category"] += ann_b.metadata["category"]

    return sorted(res_a + res_b, key=lambda it: it.beg)


def merge_sort(lanns: list[list[Ann]]) -> list[Ann]:
    """
    lanns : a list of list of Ann
    output : sorted list of Ann which results from merging all the sublists of lanns
    """
    if len(lanns) == 0:
        return []
    elif len(lanns) == 1:
        return lanns[0]
    elif len(lanns) == 2:
        return sub_merge_sort(lanns[0], lanns[1])
    else:
        return sub_merge_sort(lanns[0], merge_sort(lanns[1:]))
