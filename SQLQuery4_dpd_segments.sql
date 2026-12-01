--use home_credit;

----- phân nhóm nợ cho từng khách (trong khoang 1 year)
--WITH t AS (
--    SELECT SK_ID_CURR,
--           MAX(CASE WHEN DUE_DAY >= -365 THEN SO_NGAY_TRE END) AS MAX_DPD_12M
--    FROM installment_period
--    GROUP BY SK_ID_CURR
--)
--SELECT CASE WHEN t.SK_ID_CURR IS NULL     THEN '0. Chua co lich su'
--            WHEN t.MAX_DPD_12M IS NULL    THEN '0b. Khong co ky trong 12 thang'
--            WHEN t.MAX_DPD_12M < 10       THEN '1. No du tieu chuan'
--            WHEN t.MAX_DPD_12M < 90       THEN '2. No can chu y'
--            WHEN t.MAX_DPD_12M < 180      THEN '3. No duoi tieu chuan'
--            WHEN t.MAX_DPD_12M < 360      THEN '4. No nghi ngo'
--            ELSE                               '5. No co kha nang mat von'
--       END                                     AS debt_group_12m,
--       COUNT(*)                                AS so_khach,
--       ROUND(AVG(a.TARGET * 100.0), 2)         AS default_rate
--FROM application_train_clean a
--LEFT JOIN t ON a.SK_ID_CURR = t.SK_ID_CURR
--GROUP BY CASE WHEN t.SK_ID_CURR IS NULL     THEN '0. Chua co lich su'
--              WHEN t.MAX_DPD_12M IS NULL    THEN '0b. Khong co ky trong 12 thang'
--              WHEN t.MAX_DPD_12M < 10       THEN '1. No du tieu chuan'
--              WHEN t.MAX_DPD_12M < 90       THEN '2. No can chu y'
--              WHEN t.MAX_DPD_12M < 180      THEN '3. No duoi tieu chuan'
--              WHEN t.MAX_DPD_12M < 360      THEN '4. No nghi ngo'
--              ELSE                               '5. No co kha nang mat von'
--         END
--ORDER BY debt_group_12m;


--- gom cac ky theo id khach
--SELECT
--    SK_ID_CURR,
--    COUNT(DISTINCT SK_ID_PREV)                                AS NUM_PREV_LOANS,
--    COUNT(*)                                                  AS TOTAL_PERIODS,
--    MAX(SO_NGAY_TRE)                                          AS MAX_DPD,
--    MAX(CASE WHEN DUE_DAY >= -365 THEN SO_NGAY_TRE END)       AS MAX_DPD_12M,
--    SUM(CASE WHEN SO_NGAY_TRE > 0 THEN 1 ELSE 0 END)          AS LATE_PERIODS,
--    SUM(CASE WHEN SO_NGAY_TRE >= 10 THEN 1 ELSE 0 END)        AS LATE_10_PERIODS,
--    SUM(CHUA_TRA)                                             AS UNPAID_PERIODS
--INTO customer_dpd
--FROM installment_period
--GROUP BY SK_ID_CURR;

--- ghep vao bang application
----drop table if exists    application_dpd;
--select  a.*,
--		d.total_periods,
--		d.max_dpd,
--        d.max_dpd_12m,
--		d.late_periods,
--		d.late_10_periods,
--		d.unpaid_periods,
--		d.late_periods * 100.0 / d.total_periods as late_ratio,
--		case when d.SK_ID_CURR is null then 1 else 0 end as no_history  -- khong co lich su tra gop
--into application_dpd
--from application_train_clean a
--left join customer_dpd d on d.SK_ID_CURR = a.SK_ID_CURR;

--SELECT COUNT(*)                     AS so_dong,
--       COUNT(DISTINCT SK_ID_CURR)   AS so_khach,
--       SUM(NO_HISTORY)              AS khong_lich_su,
--       ROUND(AVG(TARGET * 100.0), 2) AS default_rate
--FROM application_dpd;


----DROP TABLE IF EXISTS application_risk;
--SELECT
--    *,
--    CASE WHEN NO_HISTORY = 1       THEN '0. Chua co lich su'
--         WHEN MAX_DPD_12M IS NULL  THEN '0b. Khong co ky trong 12 thang'
--         WHEN MAX_DPD_12M < 10     THEN '1. No du tieu chuan'
--         WHEN MAX_DPD_12M < 90     THEN '2. No can chu y'
--         ELSE                           '3-5. No xau'
--    END AS DEBT_GROUP,
--    CASE WHEN MAX_DPD_12M >= 90 THEN 1 ELSE 0 END AS IS_NPL
--INTO application_risk
--FROM application_dpd;


SELECT DEBT_GROUP,
       COUNT(*)                                                       AS so_khach,
       CAST(100.0 * COUNT(*) / SUM(COUNT(*)) OVER () AS DECIMAL(5,2)) AS ty_trong_pct,
       SUM(TARGET)                                                    AS so_default,
       ROUND(AVG(TARGET * 100.0), 2)                                  AS default_rate
FROM application_risk
GROUP BY DEBT_GROUP
ORDER BY DEBT_GROUP;


----- dùng ext_source_2 vì đây là source có đầu đủ data nhất trong 3 sources (dưới 0.3%, so với 56%-nhóm 1 và 20%-nhóm 3)
----- phân khúc rủi ro
--SELECT DEBT_GROUP,
--       CASE WHEN EXT_SOURCE_2 IS NULL  THEN '0. Khong co diem'
--            WHEN EXT_SOURCE_2 < 0.34   THEN '1. Thap'
--            WHEN EXT_SOURCE_2 < 0.61   THEN '2. Trung binh'
--            ELSE                            '3. Cao'
--       END                              AS SCORE_TIER,
--       COUNT(*)                         AS so_khach,
--       ROUND(AVG(TARGET * 100.0), 2)    AS default_rate
--FROM application_risk
--GROUP BY DEBT_GROUP,
--         CASE WHEN EXT_SOURCE_2 IS NULL  THEN '0. Khong co diem'
--              WHEN EXT_SOURCE_2 < 0.34   THEN '1. Thap'
--              WHEN EXT_SOURCE_2 < 0.61   THEN '2. Trung binh'
--              ELSE                            '3. Cao'
--         END
--ORDER BY DEBT_GROUP, SCORE_TIER;


----DROP TABLE IF EXISTS application_segment;
--SELECT
--    *,
--    CASE WHEN EXT_SOURCE_2 IS NULL  THEN '0. Khong co diem'
--         WHEN EXT_SOURCE_2 < 0.34   THEN '1. Thap'
--         WHEN EXT_SOURCE_2 < 0.61   THEN '2. Trung binh'
--         ELSE                            '3. Cao'
--    END AS SCORE_TIER,
--    CASE WHEN DEBT_GROUP = '3-5. No xau'                                  THEN '4. Rat cao'
--         WHEN DEBT_GROUP = '2. No can chu y' AND EXT_SOURCE_2 < 0.34      THEN '4. Rat cao'
--         WHEN DEBT_GROUP = '2. No can chu y'                              THEN '3. Cao'
--         WHEN EXT_SOURCE_2 < 0.34                                         THEN '3. Cao'
--         WHEN EXT_SOURCE_2 >= 0.61                                        THEN '1. Thap'
--         ELSE                                                                  '2. Trung binh'
--    END AS RISK_SEGMENT
--INTO application_segment
--FROM application_risk;


--SELECT RISK_SEGMENT,
--       COUNT(*)                                                       AS so_khach,
--       CAST(100.0 * COUNT(*) / SUM(COUNT(*)) OVER () AS DECIMAL(5,2)) AS ty_trong_pct,
--       SUM(TARGET)                                                    AS so_default,
--       ROUND(AVG(TARGET * 100.0), 2)                                  AS default_rate
--FROM application_segment
--GROUP BY RISK_SEGMENT
--ORDER BY RISK_SEGMENT;


---- tổn thất dự kiến theo risk segment
--USE home_credit;

--DROP TABLE IF EXISTS segment_pd;

--SELECT RISK_SEGMENT,
--       AVG(CAST(TARGET AS FLOAT)) AS PD
--INTO segment_pd
--FROM application_segment
--GROUP BY RISK_SEGMENT;

--SELECT * FROM segment_pd ORDER BY PD DESC;

---- tổn thất dự kiến theo khách hàng (tính bằng FLOAT để không bị làm tròn)
--DROP TABLE IF EXISTS customer_el;

--SELECT
--    a.SK_ID_CURR,
--    a.DEBT_GROUP,
--    a.RISK_SEGMENT,
--    a.AMT_CREDIT,
--    p.PD,
--    0.45                                          AS LGD,
--    CAST(a.AMT_CREDIT AS FLOAT)                   AS EAD,
--    p.PD * 0.45 * CAST(a.AMT_CREDIT AS FLOAT)     AS EL
--INTO customer_el
--FROM application_segment a
--JOIN segment_pd p ON a.RISK_SEGMENT = p.RISK_SEGMENT;

---- kiểm tra: phải ra 307511
--SELECT COUNT(*) AS so_dong FROM customer_el;

--SELECT TOP 10 *
--FROM customer_el
--ORDER BY EL DESC;

---- nhóm theo phân khúc rủi ro
--SELECT RISK_SEGMENT,
--       COUNT(*)                                                         AS so_khach,
--       MAX(PD)                                                          AS PD,
--       SUM(EAD)                                                         AS tong_EAD,
--       SUM(EL)                                                          AS tong_EL,
--       CAST(100.0 * SUM(EL) / SUM(EAD) AS DECIMAL(5,2))                  AS EL_tren_EAD_pct,
--       CAST(100.0 * SUM(EAD) / SUM(SUM(EAD)) OVER () AS DECIMAL(5,2))    AS ty_trong_EAD_pct,
--       CAST(100.0 * SUM(EL) / SUM(SUM(EL)) OVER () AS DECIMAL(5,2))      AS ty_trong_EL_pct
--FROM customer_el
--GROUP BY RISK_SEGMENT
--ORDER BY RISK_SEGMENT;