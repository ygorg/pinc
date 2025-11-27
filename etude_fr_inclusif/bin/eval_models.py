import pandas as pd
from tqdm import tqdm
from etude_fr_inclusif import (
    NaiveRBModel,
    Leia, CRFModel, AdvRBModel, DoubletCode,
    InclureModel, SuperAnnModel, Baseline
)
from etude_fr_inclusif.utils import get_fr_inclusif_data, train_test_splitter


x, y = get_fr_inclusif_data()
train_x, test_x, train_y, test_y = train_test_splitter(x, y, test_size=0.2)

# TODO: preprocess PauLLerner/oscar_inclure to evaluate detection
# from datasets import load_dataset
# ds = load_dataset('PaulLerner/oscar_inclure')
# df['train'].select(range(2000))
# df['test'].select(range(500))


models = [
    NaiveRBModel,
    Leia, CRFModel, AdvRBModel, DoubletCode,
    InclureModel, Baseline
]

metrics = {}
metrics_fine = {}

# tqdm = lambda x: x
for mc in tqdm(models):
    m = mc()
    m.fit(train_x, train_y)
    preds = m.predict(test_x)
    metrics[mc.__name__] = m.metric(test_x, test_y, preds)
    metrics_fine[mc.__name__] = m.metric(test_x, test_y, preds, fine=True)

tmp = metrics
for subset in tmp[list(tmp.keys())[0]]:
    if subset == "accuracy":
        continue
    print(subset)
    df = pd.DataFrame([{'name': k, **v[subset]} for k, v in tmp.items() if subset in v])
    print(df)
    print()

"""Evaluation aggregation de modèles"""
"""
import numpy as np
import matplotlib.pyplot as plt


gran = 0.05
x_axis = [item for item in np.arange(0, 1 + gran, gran)]
y_axes = {"precision": [], "recall": [], "f1-score": []}
for j in range(0, len(x_axis)):
    x_val = x_axis[j]
    modelSUPER = SuperAnnModel(models=models_list, weights=weights_list, tol=x_val)
    preds = modelSUPER.predict(test_x)
    for key in y_axes:
        y_axes[key].append(modelSUPER.metric(test_x, test_y, preds)[key])

fig, ax = plt.subplots()

for key in y_axes:
    ax.plot(x_axis, y_axes[key])


ax.set_xlabel("tolerance")
ax.set_ylabel("score")

best_ind = np.argmax([.0 if item is None else item for item in y_axes["f1-score"]])
best_x = x_axis[best_ind]

ax.text(
    best_x, 0.95,
    '\n'.join([
        f'Meilleur f1-score :', f'tol={best_x:.2f}',
        f'precision={y_axes["precision"][best_ind]:.4f}',
        f'recall={y_axes["recall"][best_ind]:.4f}',
        f'f1-score={y_axes["f1-score"][best_ind]:.4f}'
    ]),
    bbox={'facecolor': 'white', 'alpha': 0.4, 'pad': 10})

ax.legend(labels=y_axes.keys())

plt.savefig(script_dir + '/res/super_model_perf.png')
"""