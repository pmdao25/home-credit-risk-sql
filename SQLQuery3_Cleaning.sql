--use home_credit;
----- clean table application_train
--select SK_ID_CURR, TARGET,
--	   NAME_CONTRACT_TYPE,
--	   AMT_CREDIT,
--	   AMT_ANNUITY,
--	   AMT_GOODS_PRICE,
--	   -- Income: keep the original, add a cap version (replace outliers with P99)
--	   AMT_INCOME_TOTAL,
--	   case when AMT_INCOME_TOTAL > 472500 then 472500
--	        else AMT_INCOME_TOTAL end as AMT_INCOME_CAPPED,
--	   NAME_INCOME_TYPE,
--	   -- 365243 mean "Not working'
--	   case when DAYS_EMPLOYED = 365243 then null 
--			else DAYS_EMPLOYED end as DAYS_EMPLOYED,
--	   case when DAYS_EMPLOYED = 365243 then 1 
--			else 0 end as IS_NOT_WORKING,
--	   case when DAYS_EMPLOYED = 365243 then 'Not working'
--			when OCCUPATION_TYPE is null then 'Not stated'
--			else OCCUPATION_TYPE end as OCCUPATION_TYPE,
--	   case when ORGANIZATION_TYPE = 'XNA' then 'Not working'
--			else ORGANIZATION_TYPE end as ORGANIZATION_TYPE,
--	   -- count age and then group
--	   -DAYS_BIRTH/365 as AGE,
--	   case when -DAYS_BIRTH / 365 < 30 then '20-29'
--			when -DAYS_BIRTH / 365 < 40 then '30-39'
--			when -DAYS_BIRTH / 365 < 50 then '40-49'
--			when -DAYS_BIRTH / 365 < 60 then '50-59'
--			else '60+' end as AGE_GROUP,
--	   -- unknown values ---> NULL
--	   case when CODE_GENDER = 'XNA' then null
--			else CODE_GENDER end as CODE_GENDER,
--	   case when NAME_FAMILY_STATUS = 'Unknown' then null
--			else NAME_FAMILY_STATUS end as NAME_FAMILY_STATUS,
--	   NAME_EDUCATION_TYPE,
--	   -- Children: keep original, add group
--	   CNT_CHILDREN,
--	   case when CNT_CHILDREN = 0 then '0'
--			when CNT_CHILDREN <= 2 then '1-2'
--			else '3+' end as CHILDREN_GROUP,
--	   CNT_FAM_MEMBERS,
--	   FLAG_OWN_CAR,
--	   FLAG_OWN_REALTY,
--	   REGION_RATING_CLIENT,
--	   -- external source: keep nulls, count how many external sources each customer has
--	   EXT_SOURCE_1,
--	   EXT_SOURCE_2,
--	   EXT_SOURCE_3,
--	   case when EXT_SOURCE_1 is null then 0 else 1 end 
--	 + case when EXT_SOURCE_2 is null then 0 else 1 end
--	 + case when EXT_SOURCE_3 is null then 0 else 1 end as
--	   EXT_SOURCE_COUNT,
--	   -- Payment burden: annuity divided by income
--	   AMT_ANNUITY/AMT_INCOME_TOTAL as DTI

--into application_train_clean
--from application_train;

--- check the result:
--select count(*) from application_train;
--select count(*) from application_train_clean;

--select sum(IS_NOT_WORKING) as flag_not_working,
--	   sum(case when DAYS_EMPLOYED is null then 1 else 0 end) as days_employed_null,
--	   sum(case when OCCUPATION_TYPE = 'Not working' then 1 else 0 end) as occupation_not_working,
--	   sum(case when ORGANIZATION_TYPE = 'Not working' then 1 else 0 end) as organization_not_working,
--	   sum(case when CODE_GENDER is null then 1 else 0 end) as gender_null,
--	   sum(case when NAME_FAMILY_STATUS is null then 1 else 0 end) as family_status_null,
--	   max(AMT_INCOME_TOTAL) as income_max,
--	   max(AMT_INCOME_CAPPED) as income_capped_max,
--	   round(avg(target*100.0),2) as default_rate
--from application_train_clean;


----- table installments_payments
--select SK_ID_CURR, SK_ID_PREV, NUM_INSTALMENT_NUMBER,
--	   count(*) as so_lan_tra,
--	   max(DAYS_INSTALMENT) as DUE_DAY,
--	   max(case when DAYS_ENTRY_PAYMENT is null then 1 else 0 end) as CHUA_TRA,
--	   max(case
--				when DAYS_ENTRY_PAYMENT is null then -DAYS_INSTALMENT
--				when DAYS_ENTRY_PAYMENT > DAYS_INSTALMENT then DAYS_ENTRY_PAYMENT - DAYS_INSTALMENT
--				else 0 
--				end) as SO_NGAY_TRE  
--into installment_period
--from installments_payments
--group by SK_ID_CURR, SK_ID_PREV, NUM_INSTALMENT_NUMBER

--select top 10 * from installment_period;

--SELECT *
--FROM installment_period
--WHERE SK_ID_PREV = 1661691
--ORDER BY NUM_INSTALMENT_NUMBER;

--SELECT NUM_INSTALMENT_VERSION, COUNT(*) AS so_dong
--FROM installments_payments
--WHERE SK_ID_PREV = 1661691
--GROUP BY NUM_INSTALMENT_VERSION;

--SELECT CASE WHEN ky_dau = 1 THEN 'Bat dau tu ky 1' ELSE 'Bat dau sau ky 1' END AS nhom,
--       COUNT(*) AS so_khoan_vay
--FROM (
--    SELECT SK_ID_PREV, MIN(NUM_INSTALMENT_NUMBER) AS ky_dau
--    FROM installment_period
--    GROUP BY SK_ID_PREV
--) t
--GROUP BY CASE WHEN ky_dau = 1 THEN 'Bat dau tu ky 1' ELSE 'Bat dau sau ky 1' END;


--select  count(*) as so_ky,
--		sum(case when so_lan_tra > 1 then 1 else 0 end) as ky_tra_nhieu_lan,
--		sum(chua_tra) as ky_chua_tra,
--		sum(case when so_ngay_tre > 0 then 1 else 0 end) as ky_tre,
--		max(so_ngay_tre) as tre_nhieu_nhat
--from installment_period;

----- nhóm nợ theo kỳ
--select case when so_ngay_tre < 10 then 'Nhom 1 - No du tieu chuan'
--			when so_ngay_tre < 90 then 'Nhom 2 - No can chu y'
--			when so_ngay_tre < 180 then 'Nhom 3 - No duoi tieu chuan'
--			when so_ngay_tre < 360 then 'Nhom 4 - No nghi ngo'
--			else 'Nhom 5 - No co kha nang mat von' end as nhom_no_theo_ky,
--			count(*) as so_ky,
--			cast(100.0 * count(*)/sum(count(*)) over () as decimal (5,2)) as ty_trong
--from installment_period
--group by case when so_ngay_tre < 10 then 'Nhom 1 - No du tieu chuan'
--			when so_ngay_tre < 90 then 'Nhom 2 - No can chu y'
--			when so_ngay_tre < 180 then 'Nhom 3 - No duoi tieu chuan'
--			when so_ngay_tre < 360 then 'Nhom 4 - No nghi ngo'
--			else 'Nhom 5 - No co kha nang mat von' end
--order by nhom_no_theo_ky;


--SELECT TOP 10 *
--FROM installment_period
--ORDER BY SO_NGAY_TRE DESC;


--SELECT *
--FROM installments_payments
--WHERE SK_ID_PREV = 1985467 AND NUM_INSTALMENT_NUMBER = 10;