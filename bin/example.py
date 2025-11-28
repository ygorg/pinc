from pinc.super_model import SuperAnnModel
from pinc.adv_rule_based import AdvRBModel
from pinc.inclure import InclureModel

"""
An example of prediction by a model
"""

model = SuperAnnModel([AdvRBModel(), InclureModel()], tol=0.8)

text = "Je vous souhaite à toutes les infirmières et tous les infirmiers, les étudiants sont là, l'écrivaine aussi."

print(model.predict(text))
