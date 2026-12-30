{{ config(enabled=false) }}

SELECT
	DOCNO   as PROJECT_NAME,
    IVNUMA  as INVOICE_NUM,
    CURDATE, --תאריך אסמכתא
    FNCDATE,-- תאריך ערך
    BALDATE, --תאריך מאזן
    IVNUM  as RECEIPT_NUM,  
    RINCIPALVATCODE, --קוד אופן תשלום
    RINCIPALVATDES,
    PEREXTRACTION,
    PRICEINOUT as TOTPRICE, --סכום התקבול/תשלום
    TOTKEREN, --סכום הקרן
    TOTMAAM, --סכום המעמ
    CASHFLOWCLASSIFDES AS CLASSIFICATION, --תקבול/תשלום
    CASE WHEN CASHFLOWCLASSIFDES = 'תקבול' THEN TOTPRICE ELSE -1*TOTPRICE END as TOTPRICE_TAZRIM, --עמודה שמחזיקה את סכום הקרן בפלוס או במינוס עבור סכימה לתזרים
    CASE WHEN CASHFLOWCLASSIFDES = 'תקבול' THEN TOTKEREN ELSE -1*TOTKEREN END as TOTKEREN_TAZRIM, --עמודה שמחזיקה את סכום הקרן בפלוס או במינוס עבור סכימה לתזרים
    CASE WHEN CASHFLOWCLASSIFDES = 'תקבול' THEN TOTMAAM ELSE -1*TOTMAAM END as TOTMAAM_TAZRIM, --עמודה שמחזיקה את סכום הקרן בפלוס או במינוס עבור סכימה לתזרים
    ACCNAME,
    ACCDES,
	SOURCE_DB,
    null AS IS_OVERDUE, -- האם תאריך התשלום של החשבונית עבר או לא
    'N' AS FORECASTED_CF --דגל תזרים חזוי

FROM {{ ref('ZCBS_PAYMENTRECEIPT_J') }}
--where לסנן קבלות לא זמניות

/*---------------------------------------*/
/*       הוספת תזרים עתידי חזוי        */
/*---------------------------------------*/
UNION ALL

select PROJECT_NAME,
       INVOICE_NAME as INVOICE_NUM,
       INVOICE_DATE  as CURDATE, --תאריך אסמכתא
       PAYDATE as FNCDATE, --תאריך ערך בתזרים = תאריך פרעון בחשבונית ספק
       BALDATE,    --תאריך מאזן
       null as RECEIPT_NUM,  
       null as RINCIPALVATCODE, --קוד אופן תשלום
       null as RINCIPALVATDES,
       null as PEREXTRACTION,
       TOTPRICE, --כולל מעמ
       DISPRICE AS TOTKEREN, --מחיר לפני מעמ
       TOTPRICE - DISPRICE AS TOTMAAM, --סכום המעמ
       'חשבוניות ספק מרכזות' as CLASSIFICATION,

       CASE
           WHEN DEBIT = 'D' THEN -1 * TOTPRICE
           ELSE TOTPRICE
       END AS TOTPRICE_TAZRIM,

       CASE
           WHEN DEBIT = 'D' THEN -1 * DISPRICE
           ELSE DISPRICE
       END AS TOTKEREN_TAZRIM,

       CASE
           WHEN DEBIT = 'D' THEN -1 * (TOTPRICE - DISPRICE)
           ELSE (TOTPRICE - DISPRICE)
       END AS TOTMAAM_TAZRIM,
      
       SUPNAME AS ACCNAME,
       null as ACCDES,
       SOURCE_DB,

       CASE
         WHEN PAYDATE < CURRENT_DATE()
         AND PAYDATE IS NOT NULL
         THEN 1
         ELSE 0
       END AS IS_OVERDUE, -- האם תאריך התשלום של החשבונית עבר או לא

       'Y' AS FORECASTED_CF --דגל תזרים חזוי

FROM {{ ref('PINVOICES_STG') }} inv
WHERE FINAL = 'Y'
AND IS_CANCELED IS NULL
AND NOT EXISTS (
    SELECT 1 
    FROM {{ ref('ZCBS_PAYMENTRECEIPT_J') }} cf
    WHERE cf.IVNUMA = inv.INVOICE_NAME
    AND cf.SOURCE_DB = inv.SOURCE_DB)



UNION ALL

select PROJECT_NAME,
       INVOICE_NAME as INVOICE_NUM,
       INVOICE_DATE  as CURDATE, --תאריך אסמכתא
       PAYDATE as FNCDATE, --תאריך ערך בתזרים = תאריך פרעון בחשבונית ספק
       BALDATE,    --תאריך מאזן
       null as RECEIPT_NUM,  
       null as RINCIPALVATCODE, --קוד אופן תשלום
       null as RINCIPALVATDES,
       null as PEREXTRACTION,
       TOTPRICE, --כולל מעמ
       DISPRICE AS TOTKEREN, --מחיר לפני מעמ
       TOTPRICE - DISPRICE AS TOTMAAM, --סכום המעמ
       'חשבוניות ספק' as CLASSIFICATION,
       CASE
           WHEN DEBIT = 'D' THEN -1 * TOTPRICE
           ELSE TOTPRICE
       END AS TOTPRICE_TAZRIM,

       CASE
           WHEN DEBIT = 'D' THEN -1 * DISPRICE
           ELSE DISPRICE
       END AS TOTKEREN_TAZRIM,

       CASE
           WHEN DEBIT = 'D' THEN -1 * (TOTPRICE - DISPRICE)
           ELSE (TOTPRICE - DISPRICE)
       END AS TOTMAAM_TAZRIM,

       SUPNAME AS ACCNAME,
       null as ACCDES,
       SOURCE_DB,

       CASE
         WHEN PAYDATE < CURRENT_DATE()
         AND PAYDATE IS NOT NULL
         THEN 1
         ELSE 0
       END AS IS_OVERDUE, -- האם תאריך התשלום של החשבונית עבר או לא

       'Y' AS FORECASTED_CF --דגל תזרים חזוי

FROM {{ ref('YINVOICES_STG') }} inv
WHERE FINAL = 'Y'
AND IS_CANCELED IS NULL
AND NOT EXISTS (
    SELECT 1 
    FROM {{ ref('ZCBS_PAYMENTRECEIPT_J') }} cf
    WHERE cf.IVNUMA = inv.INVOICE_NAME
    AND cf.SOURCE_DB = inv.SOURCE_DB)


UNION ALL

select PROJECT_NAME,
       INVOICE_NAME as INVOICE_NUM,
       INVOICE_DATE  as CURDATE, --תאריך אסמכתא
       PAYDATE as FNCDATE, --תאריך ערך בתזרים = תאריך פרעון בחשבונית ספק
       BALDATE,    --תאריך מאזן
       null as RECEIPT_NUM,  
       null as RINCIPALVATCODE, --קוד אופן תשלום
       null as RINCIPALVATDES,
       null as PEREXTRACTION,
       TOTPRICE, --כולל מעמ
       DISPRICE AS TOTKEREN, --מחיר לפני מעמ
       TOTPRICE - DISPRICE AS TOTMAAM, --סכום המעמ
       'חשבוניות מרכזות' as CLASSIFICATION,
       CASE
           WHEN DEBIT = 'D' THEN -1 * TOTPRICE
           ELSE TOTPRICE
       END AS TOTPRICE_TAZRIM,

       CASE
           WHEN DEBIT = 'D' THEN -1 * DISPRICE
           ELSE DISPRICE
       END AS TOTKEREN_TAZRIM,

       CASE
           WHEN DEBIT = 'D' THEN -1 * (TOTPRICE - DISPRICE)
           ELSE (TOTPRICE - DISPRICE)
       END AS TOTMAAM_TAZRIM,

       SUPNAME AS ACCNAME,
       null as ACCDES,
       SOURCE_DB,

       CASE
         WHEN PAYDATE < CURRENT_DATE()
         AND PAYDATE IS NOT NULL
         THEN 1
         ELSE 0
       END AS IS_OVERDUE, -- האם תאריך התשלום של החשבונית עבר או לא

       'Y' AS FORECASTED_CF --דגל תזרים חזוי

FROM {{ ref('CINVOICES_STG') }} inv
WHERE FINAL = 'Y'
AND IS_CANCELED IS NULL
AND NOT EXISTS (
    SELECT 1 
    FROM {{ ref('ZCBS_PAYMENTRECEIPT_J') }} cf
    WHERE cf.IVNUMA = inv.INVOICE_NAME
    AND cf.SOURCE_DB = inv.SOURCE_DB)