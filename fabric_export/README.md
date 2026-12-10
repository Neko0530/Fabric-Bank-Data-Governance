# Fabric export

Files downloaded from my Microsoft Fabric workspace (Bank Marketing) on 10 Dec 2026.

| File | What it is |
|---|---|
| `nb_load_bank_transactions.ipynb` | The notebook that loads `bank_transactions.csv` into a Delta table (same code as `code/nb_load_bank_transactions.py`). |
| `Bank_Data_Governance_Dashboard.pbix` | The 3-page governance report. |

The `.pbix` file is a **live-connected** copy downloaded from the Power BI service. It holds the report pages and visuals but no data: it connects to the published semantic model, so it opens in Power BI Desktop only for someone signed in with access to that Fabric workspace. Fabric does not allow an offline copy with data for Direct Lake models. The model is in `code/model.tmdl` and the T-SQL views are in `code/governance_views_v2.sql`.
