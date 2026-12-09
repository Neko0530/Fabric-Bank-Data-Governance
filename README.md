# Bank Data Governance Dashboard: Microsoft Fabric + Power BI

An end-to-end **Microsoft Fabric** project that adds a **data governance layer** to 1M+ real-style Indian bank transactions and presents it as a 3-page interactive **Power BI** report.

It answers four governance questions:

- **Who owns which data?** Chief Data Officer, then Data Owners, Data Stewards, Data Custodians and Data Consumers
- **How clean is the data?** Compliance score: the share of records with no missing or invalid customer details
- **Where is the risk?** High-value transactions and Restricted (HNI) records
- **What should each branch do next?** Rule-based recommended actions

![Overview](images/01_overview.jpg)

---

## Key insight

Overall compliance is **94.3%**, but for **high-value transactions (₹1 lakh+) it drops to 63.1%**, and the **East zone is only 39% compliant**. The records that matter most are the least complete.

![High risk bookmark](images/05_bookmark_high_risk.jpg)

---

## Architecture

```
CSV (Kaggle, 1,048,567 rows)
   │  Lakehouse "Banks" › Files
   ▼
PySpark notebook (beginner-friendly, 5 steps)
   │  rename invalid column, convert dates
   ▼
Delta table: bank_transactions
   │  SQL analytics endpoint
   ▼
T-SQL governance views
   vw_gov_zone · vw_gov_branch · vw_gov_roles · vw_gov_transactions
   ▼
Semantic model: sm_bank_governance  (relationships + 15 DAX measures, applied with one TMDL script)
   ▼
Power BI report: 3 pages, slicers, drill-through, bookmarks, page navigation
```

| Layer | Tool | File |
|---|---|---|
| Ingestion | Fabric Notebook (PySpark) | [`code/nb_load_bank_transactions.py`](code/nb_load_bank_transactions.py) |
| Governance logic | T-SQL views (SQL analytics endpoint) | [`code/governance_views_v2.sql`](code/governance_views_v2.sql) |
| Semantic model | TMDL view (relationships + DAX) | [`code/model.tmdl`](code/model.tmdl) |
| Reporting | Power BI (Fabric web editor) | screenshots below |

---

## Governance model

| Role | Level | Scope | PII access |
|---|---|---|---|
| Chief Data Officer | 1 | All zones | Full |
| Data Owner | 2 | One zone (West, North, South, East, Rest of India) | Full |
| Data Steward | 3 | One branch (city) | Masked |
| Data Custodian | 4 | Storage, security and backup for a zone | Technical only |
| Data Consumer | 5 | Reads certified reports | No PII |

Each transaction is tagged with:

- **Branch / Zone**: from the customer's city
- **RiskLevel**: High at ₹1,00,000 or more, Medium at ₹10,000 or more, otherwise Low
- **Segment**: HNI (₹10L+ balance), Affluent, Mass Retail, or Unknown
- **Classification**: Restricted (HNI) or Confidential
- **DataIssue / Status**: Invalid DOB, Missing Gender, Missing Balance, Missing Location, otherwise **Compliant**

![Semantic model](images/06_semantic_model.jpg)

---

## Report pages

**1. Overview**: KPIs, compliance by branch, status and risk split, owners per zone, bookmark buttons, reset button

**2. Governance Hierarchy**: decomposition tree (Zone > Data Owner > Branch > Steward) and the full roles table

![Hierarchy](images/02_governance_hierarchy.jpg)

**3. Insights & Actions**: compliance trend, records needing review by branch and issue, recommended action per branch. This page is also a **drill-through target** for any branch.

![Insights](images/03_insights_actions.jpg)

**Drill-through example (right-click MUMBAI › Drill through):**

![Drill-through](images/04_drillthrough_branch.jpg)

---

## Key DAX measures

```DAX
Compliance Score   = DIVIDE([Compliant Txns], [Total Transactions])
High Risk %        = DIVIDE([High Risk Txns], [Total Transactions])
Compliance Status  = IF(ISBLANK([Compliance Score]), BLANK(),
                       IF([Compliance Score] >= 0.95, "On Track",
                       IF([Compliance Score] >= 0.90, "Watch", "Action Needed")))
Recommended Action = IF(ISBLANK([Compliance Score]), BLANK(),
                       IF([Compliance Score] < 0.95, "Data Owner: fix missing customer details",
                       IF([High Risk %] > 0.02, "Data Steward: review high-value transactions",
                       "Healthy: keep quarterly review")))
```

---

## How to reproduce

1. Create a Fabric workspace and a Lakehouse, then upload `bank_transactions.csv` to **Files**
2. Run `code/nb_load_bank_transactions.py` in a notebook attached to the Lakehouse
3. Open the Lakehouse **SQL analytics endpoint** and run `code/governance_views_v2.sql`
4. **New semantic model**: select the 4 `vw_gov_*` views, open **TMDL view**, paste `code/model.tmdl` and click **Apply**
5. Click **New report** and build the 3 pages, or adapt the layout shown above

## What I'd improve next

- Store the governed view as a Delta table so the model runs fully in **Direct Lake** (views fall back to DirectQuery and are slower)
- Add **row-level security** so each Data Owner only sees their own zone
- Add Microsoft Purview sensitivity labels for Restricted data

---

**Dataset:** [Bank Customer Segmentation (1M+ transactions), Kaggle](https://www.kaggle.com/datasets/shivamb/bank-customer-segmentation)
**Note:** The governance roles and people's names are fictional and were created for this demo.

**Tools:** Microsoft Fabric · Lakehouse · PySpark · T-SQL · Power BI · DAX · TMDL

*Built by Suraj Narayanan Kutty, Data Analytics & AI Engineering*
