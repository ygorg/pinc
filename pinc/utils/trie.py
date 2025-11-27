class TrieNode:
    """
    Node of a Trie
    Each node is associated to a char
    A path from the root to any other node is associated to a word (formed by concatenating every char associated to every node through the path)
    """

    def __init__(self, c: str):
        """
        c : char associated to this node
        """
        self.char = c
        self.children = {}  # contains children
        self.exbit = False  # indicates whether the word associated to the path coming from the root to this node exists or not

    def add(self, suff: str) -> None:
        """
        suff : word added to the Trie
        """
        if len(suff) > 0:
            c = suff[0]
            if c not in self.children:
                self.children[c] = TrieNode(c)
            self.children[c].add(suff[1:])
        else:
            self.exbit = True

    def exists(self, wd: str) -> bool:
        """
        wd : a word
        output : a boolean indicating wheter wd exists in the Trie
        """
        if len(wd) == 0:
            return self.exbit
        else:
            return wd[0] in self.children and self.children[wd[0]].exists(wd[1:])


class Trie(TrieNode):
    """
    Trie class (actually the root of a Trie)
    """

    def __init__(self, loadfrom: list[str]):
        """
        loadfrom : list of strings added to the Trie
        """
        super().__init__('')
        for wd in loadfrom:
            self.add(wd)
