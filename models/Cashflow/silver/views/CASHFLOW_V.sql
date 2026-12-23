SELECT
    -- מזהים ונתוני פרויקט
    b.PROJECT_NAME                           AS "מספר פרויקט",
    b.INVOICE_NUM                            AS "חשבונית",
    b.RECEIPT_NUM                            AS "תקבול/תשלום",
   -- b.INVOICE_DATE                           AS "ת. תקבול", 
    b.BALDATE                                AS "Date", -- תאריך למאזן
    b.FNCDATE                                AS "תאריך ערך",
    b.TOTPRICE                               AS "סכום התקבול/תשלום",
    b.TOTPRICE  /1000                        AS "סכום התקבול/תשלום באלפי שח",
    b.TOTKEREN                               AS "סכום הקרן", 
    b.TOTKEREN /1000                         AS "סכום הקרן באלפי שח",
    b.PEREXTRACTION                          AS "אחוז המע""מ",
    b.TOTMAAM                                AS "סכום המע""מ",
    b.TOTMAAM /1000                          AS "סכום המע""מ באלפי שח",
    b.TOTPRICE_TAZRIM /1000                  AS "תזרים באלפי שח",
    b.TOTKEREN_TAZRIM /1000                  AS "תזרים - קרן באלפי שח",
    b.TOTMAAM_TAZRIM /1000                   AS "תזרים - מעמ באלפי שח",
    b.CLASSIFICATION                         AS "סיווג",
    b.RINCIPALVATCODE                        AS "קוד אופן תשלום",
    b.RINCIPALVATDES                         AS "תיאור אופן תשלום",
    b.ACCNAME                                AS "מספר חשבון",
    b.ACCDES                                 AS "תאור חשבון",
    b.CURDATE                                AS "ת. אסמכתא",
    b.SOURCE_DB                              AS "חברה",
    b.INVOICE_TOTPRICE                       AS "סכום חשבונית",
    b.INVOICE_TOTKEREN                       AS "סכום חשבונית - קרן בלבד",
    b.INVOICE_TOTMAAM                        AS "סכום המע""מ חשבונית",
    b.INVOICE_TOTPRICE/1000                  AS "סכום חשבונית באלפי שח",
    b.INVOICE_TOTKEREN/1000                  AS "סכום חשבונית - קרן בלבד באלפי שח",
    b.INVOICE_TOTMAAM/1000                   AS "סכום המע""מ חשבונית באלפי שח",
    b.IS_INVOICE_EXCEPTION,
    b.IS_INVOICE_EXCEPTION                   AS "דגל חריגים",
    b.INVOICE_EXCEPTION_REASON               AS "הסבר אי התאמה",
    b.CF_DIRECTION                           AS "הכנסות/הוצאות",
    b.FORECASTED_CF --דגל תזרים חזוי
FROM {{ ref('CASHFLOW_STG') }} b 

{{ join_valid_projects('b.PROJECT_NAME', 'b.SOURCE_DB') }}