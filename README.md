# Home Credit – Credit Risk Analysis in SQL

A personal SQL Server project on the Home Credit Default Risk dataset. It turns raw loan and repayment data into debt groups based on Vietnam's Circular 31/2024/TT-NHNN, validates them against actual defaults, combines them with an external credit score into risk segments, and estimates expected loss.

## Key results

- **Debt groups predict default.** Using the worst days past due in the 12 months before application, the default rate rises from 7.77% (standard debt) to 17.67% (special mention) and 22.86% (non-performing, groups 3–5).
- **Four risk segments, from 4.3% to 25.0% default.** The highest segment is 5.8x riskier than the lowest, a wider spread than debt groups (2.9x) or the credit score (4.2x) alone.
- **Risk is concentrated.** The 22% of customers in the two high-risk segments account for 41% of defaults.
- **Expected loss is concentrated too.** These segments hold 19% of exposure but about 38% of expected loss.

## What this project measures

| Measure | Definition |
|---|---|
| Default rate | Share of customers with `TARGET = 1` (payment difficulties on the current loan). Overall: 8.07% |
| Days past due (DPD) | Payment date minus due date, per instalment of previous loans |
| Debt group | Customer classification by worst DPD, using the Circular 11 thresholds (10, 90, 180, 360 days) |
| Risk segment | Debt group combined with `EXT_SOURCE_2` |
| Expected loss (EL) | PD × LGD × EAD, per customer and per segment |

## Data

Source: [Home Credit Default Risk (Kaggle)](https://www.kaggle.com/c/home-credit-default-risk/data). Data files are not included.

| Table | Rows | One row is |
|---|---|---|
| `application_train` | 307,511 | One loan application (one customer), with `TARGET` |
| `installments_payments` | 13,605,401 | One payment towards an instalment of a previous loan |

From the 122 columns of `application_train`, 23 are kept: loan terms, repayment capacity, demographics and external credit scores.

## Workflow and SQL files

| File | Steps | Output tables |
|---|---|---|
| `SQLQuery1_Load data.sql` | Load both tables, select 23 columns, set data types, add indexes, verify row counts | `application_train`, `installments_payments` |
| `SQLQuery2_Profiling.sql` | Missing data, percentiles and outliers, default rate by category and by band, consistency checks, structure of the instalment table | none (analysis only) |
| `SQLQuery3_Cleaning.sql` | Clean the application table without deleting rows. Merge payments into instalments and compute days past due | `application_train_clean`, `installment_period` |
| `SQLQuery4_dpd&segments.sql` | Aggregate per customer, assign debt groups, validate, build risk segments, compute expected loss | `customer_dpd`, `application_dpd`, `application_risk`, `application_segment`, `customer_el` |

## Step by step

### 1. Profiling: what the data shows

External credit scores separate risk far better than income. Customers split into five equal groups per variable:

| Variable | Default, lowest group | Highest group | Spread |
|---|---|---|---|
| `EXT_SOURCE_3` | 16.39% | 3.38% | 4.8x |
| `EXT_SOURCE_1` | 14.58% | 3.04% | 4.8x |
| `EXT_SOURCE_2` | 15.19% | 3.59% | 4.2x |
| `AMT_INCOME_TOTAL` | 6.8% to 8.7% across all groups, no trend | | 1.3x |

Other findings:
- `DAYS_EMPLOYED = 365243` is a code for pensioners and unemployed customers (55,374 customers, 18%), the same group as `ORGANIZATION_TYPE = 'XNA'`.
- Income has an extreme outlier: a maximum of 117 million against a 99th percentile of 472,500.
- Only 21 customers report seven or more children. The two with 19 children are single and under 31, which points to entry errors.
- `CNT_FAM_MEMBERS` always equals children plus 1 or 2 depending on marital status, so it is a derived column.

### 2. Cleaning: no rows deleted

| Problem | Treatment |
|---|---|
| Income outlier | New column capped at P99, original kept |
| `DAYS_EMPLOYED = 365243` | Set to NULL, flag `IS_NOT_WORKING` added |
| `ORGANIZATION_TYPE = 'XNA'`, missing `OCCUPATION_TYPE` | Labelled `Not working` or `Not stated` |
| `CODE_GENDER = 'XNA'` (4 rows), `NAME_FAMILY_STATUS = 'Unknown'` (2 rows) | Set to NULL |
| Extreme child counts | Grouped as 0, 1–2, 3+ |
| Missing `EXT_SOURCE` | Kept as NULL, count of available scores added |

After cleaning: 307,511 rows and an 8.07% default rate, both unchanged. The four columns describing non-working customers all count exactly 55,374.

### 3. Days past due per instalment

The 13.6 million payment rows merge into 12.86 million instalments: 5.7% of instalments were paid in several parts, so lateness is measured per instalment, taking the latest payment. Unpaid instalments count as late up to the application date.

### 4. Debt groups and validation

A first version used the worst lateness in the customer's whole history. Validation showed the default rate rising from group 1 to group 3, then falling to 8.08% in group 5. Lateness from many years ago no longer reflects current risk, and Circular 11 classifies by current status. The final version uses the worst lateness in the 12 months before application:

| Debt group | Customers | Default rate |
|---|---|---|
| 0. No repayment history | 15,868 | 5.98% |
| 0b. No instalment in last 12 months | 74,135 | 8.25% |
| 1. Standard | 208,883 | 7.77% |
| 2. Special mention | 8,275 | 17.67% |
| 3–5. Non-performing | 350 | 22.86% |

Groups 3 to 5 are merged because they hold only 350 customers. Under Circular 11, non-performing debt is exactly groups 3 to 5.

Customers with no repayment history at Home Credit default less often than average, so they keep their own label rather than joining group 1.

### 5. Risk segments

Debt group (recent behaviour) is combined with `EXT_SOURCE_2` (external assessment). `EXT_SOURCE_2` is used because it is almost complete (under 0.3% missing). Its thresholds of 0.34 and 0.61 come from its quintile boundaries.

| Segment | Rule | Customers | Default rate |
|---|---|---|---|
| 1. Low | Score of 0.61 or more, no significant arrears | 118,818 (38.6%) | 4.30% |
| 2. Medium | Everything else | 121,029 (39.4%) | 7.80% |
| 3. High | Special mention, or score under 0.34 | 65,095 (21.2%) | 14.79% |
| 4. Very high | Non-performing, or special mention with a low score | 2,569 (0.8%) | 25.03% |

High and Very high together hold 22% of customers and 41% of defaults.

### 6. Expected loss

EL = PD × LGD × EAD, where PD is the segment default rate, LGD is 45% (Basel benchmark for unsecured loans) and EAD is `AMT_CREDIT`.

| Segment | Share of EAD | Share of EL | EL / EAD |
|---|---|---|---|
| 1. Low | 42.6% | 23.7% | 1.94% |
| 2. Medium | 38.2% | 38.5% | 3.51% |
| 3. High | 18.6% | 35.7% | 6.66% |
| 4. Very high | 0.6% | 2.1% | 11.26% |

Each unit lent to the High segment carries about 3.4 times the expected loss of a unit lent to the Low segment. Riskier customers also borrow less on average: about 456 thousand in Very high against 660 thousand in Low.

## SQL techniques

- `BULK INSERT`, indexes, `SELECT ... INTO`
- `CASE WHEN` for cleaning rules, groups and segments
- Aggregation in two stages (payment to instalment, instalment to customer) before `LEFT JOIN`, to avoid row multiplication
- Window functions: `NTILE`, `SUM(COUNT(*)) OVER ()`, `PARTITION BY`
- `CROSS APPLY (VALUES ...)` to unpivot and profile many columns in one query
- `APPROX_PERCENTILE_CONT` for percentiles
- Validation checks after every step: row counts, default rate, cross-column consistency

## Limitations

- The data is not from the Vietnamese market. Circular 11 thresholds are applied to demonstrate the method.
- The 12-month window caps lateness at about 365 days, so groups 4 and 5 are almost empty and groups 3–5 are merged.
- Lateness takes the worst payment of an instalment. A small payment recorded years late can push a whole instalment into a high group.
- 3.3% of previous loans do not start at instalment 1, partly credit cards. Lateness is measured only on recorded instalments.
- Credit cards are treated the same way as instalment loans.
- LGD is an assumption, not estimated from data. EAD uses the original loan amount, without repayments or credit conversion factors, so expected loss is conservative.
- Results show correlation, not causation.

## Possible extensions

- Debt classification by DPD bucket, calculate roll rate, vintage analysis.
- Use the average of available `EXT_SOURCE` scores instead of `EXT_SOURCE_2` alone.
- Compare 6, 12 and 24-month windows for debt groups.
- Market risk on stock price data: volatility, historical VaR, maximum drawdown.

## Tools

SQL Server, SQL Server Management Studio.
