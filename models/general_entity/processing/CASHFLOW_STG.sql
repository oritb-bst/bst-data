WITH CASHFLOW AS (

    /* תזרים בפועל */
    SELECT
        DOCNO AS PROJECT_NAME,
        IVNUMA AS INVOICE_NUM,
        CURDATE,
        FNCDATE,
        BALDATE,
        IVNUM AS RECEIPT_NUM,
        RINCIPALVATCODE,
        RINCIPALVATDES,
        PEREXTRACTION,
        PRICEINOUT AS TOTPRICE,
        TOTKEREN,
        TOTMAAM,
        CASHFLOWCLASSIFDES AS CLASSIFICATION,

        CASE
            WHEN CASHFLOWCLASSIFDES = 'תקבול' THEN 1
            ELSE -1
        END AS SIGN_MULTIPLIER,

        ACCNAME,
        ACCDES,
        SOURCE_DB,
        NULL AS IS_OVERDUE,
        'N' AS FORECASTED_CF,
        NULL AS HAS_RECEIPT

    FROM {{ ref('ZCBS_PAYMENTRECEIPT_J') }}

),

/* איחוד של שלוש טבלאות החשבוניות */
INVOICES_RAW AS (

    SELECT
        PROJECT_NAME,
        INVOICE_NAME,
        INVOICE_DATE,
        PAYDATE,
        BALDATE,
        TOTPRICE,
        DISPRICE,
        DEBIT,
        SUPNAME,
        SOURCE_DB,
        FINAL,
        IS_CANCELED,
        'חשבוניות ספק מרכזות' AS CLASSIFICATION

    FROM {{ ref('PINVOICES_STG') }}

    UNION ALL

    SELECT
        PROJECT_NAME,
        INVOICE_NAME,
        INVOICE_DATE,
        PAYDATE,
        BALDATE,
        TOTPRICE,
        DISPRICE,
        DEBIT,
        SUPNAME,
        SOURCE_DB,
        FINAL,
        IS_CANCELED,
        'חשבוניות ספק' AS CLASSIFICATION

    FROM {{ ref('YINVOICES_STG') }}

    UNION ALL

    SELECT
        PROJECT_NAME,
        INVOICE_NAME,
        INVOICE_DATE,
        PAYDATE,
        BALDATE,
        TOTPRICE,
        DISPRICE,
        DEBIT,
        SUPNAME,
        SOURCE_DB,
        FINAL,
        IS_CANCELED,
        'חשבוניות מרכזות' AS CLASSIFICATION

    FROM {{ ref('CINVOICES_STG') }}

),

/* חישוב דגלים ונתונים משותפים לחשבוניות */
INVOICES AS (

    SELECT
        inv.*,

        /* סכומים עם סימן */
        inv.TOTPRICE * CASE WHEN inv.DEBIT = 'D' THEN 1 ELSE -1 END AS INVOICE_TOTPRICE,
        inv.DISPRICE * CASE WHEN inv.DEBIT = 'D' THEN 1 ELSE -1 END AS INVOICE_TOTKEREN,
        (inv.TOTPRICE - inv.DISPRICE)
            * CASE WHEN inv.DEBIT = 'D' THEN 1 ELSE -1 END AS INVOICE_TOTMAAM,

        /* האם קיימת קבלה עבור החשבונית */
        CASE
            WHEN EXISTS (
                SELECT 1
                FROM {{ ref('ZCBS_PAYMENTRECEIPT_J') }} cf
                WHERE cf.IVNUMA = inv.INVOICE_NAME
                  AND cf.SOURCE_DB = inv.SOURCE_DB
            )
            THEN 1
            ELSE 0
        END AS HAS_RECEIPT,

        /* האם מועד התשלום עבר */
        CASE
            WHEN inv.PAYDATE IS NOT NULL
                 AND inv.PAYDATE < CURRENT_DATE()
            THEN 1
            ELSE 0
        END AS IS_OVERDUE,

        /* סימן הסכום */
        CASE
            WHEN inv.DEBIT = 'D' THEN 1
            ELSE -1
        END AS SIGN_MULTIPLIER

    FROM INVOICES_RAW inv

),


/* תזרים הוספת נתוני חשבונית לתזרים בפועל */
CASHFLOW_WITH_FLAG AS (

    SELECT
        cf.*,

        CASE
            WHEN inv.INVOICE_NAME IS NOT NULL THEN 1
            ELSE 0
        END AS INVOICE_IS_LINKED_TO_CF,

        inv.INVOICE_TOTPRICE,
        inv.INVOICE_TOTKEREN,
        inv.INVOICE_TOTMAAM

    FROM CASHFLOW cf

    LEFT JOIN (
        SELECT DISTINCT
            INVOICE_NAME,
            SOURCE_DB,
            INVOICE_TOTPRICE,
            INVOICE_TOTKEREN,
            INVOICE_TOTMAAM
        FROM INVOICES
        WHERE HAS_RECEIPT = 1
    ) inv
        ON cf.INVOICE_NUM = inv.INVOICE_NAME
       AND cf.SOURCE_DB = inv.SOURCE_DB

),

/* תזרים חזוי */
FORECAST_CF AS (

    SELECT
        PROJECT_NAME,
        INVOICE_NAME AS INVOICE_NUM,
        INVOICE_DATE AS CURDATE,
        PAYDATE AS FNCDATE,
        BALDATE,
        NULL AS RECEIPT_NUM,
        NULL AS RINCIPALVATCODE,
        NULL AS RINCIPALVATDES,
        NULL AS PEREXTRACTION,
        TOTPRICE,
        DISPRICE AS TOTKEREN,
        TOTPRICE - DISPRICE AS TOTMAAM,
        CLASSIFICATION,
        SIGN_MULTIPLIER,
        SUPNAME AS ACCNAME,
        NULL AS ACCDES,
        SOURCE_DB,
        IS_OVERDUE,
        'Y' AS FORECASTED_CF,
        HAS_RECEIPT

    FROM INVOICES

    WHERE FINAL = 'Y'
      AND IS_CANCELED IS NULL

),

/* איחוד תזרים בפועל ותזרים חזוי */
ALL_CASHFLOW AS (

    SELECT
        PROJECT_NAME,
        INVOICE_NUM,
        CURDATE,
        FNCDATE,
        BALDATE,
        RECEIPT_NUM,
        RINCIPALVATCODE,
        RINCIPALVATDES,
        PEREXTRACTION,
        TOTPRICE,
        TOTKEREN,
        TOTMAAM,
        CLASSIFICATION,
        SIGN_MULTIPLIER,
        ACCNAME,
        ACCDES,
        SOURCE_DB,
        IS_OVERDUE,
        FORECASTED_CF,
        HAS_RECEIPT,
        INVOICE_IS_LINKED_TO_CF,
        INVOICE_TOTPRICE,
        INVOICE_TOTKEREN,
        INVOICE_TOTMAAM

    FROM CASHFLOW_WITH_FLAG

    UNION ALL

    SELECT
        PROJECT_NAME,
        INVOICE_NUM,
        CURDATE,
        FNCDATE,
        BALDATE,
        RECEIPT_NUM,
        RINCIPALVATCODE,
        RINCIPALVATDES,
        PEREXTRACTION,
        TOTPRICE,
        TOTKEREN,
        TOTMAAM,
        CLASSIFICATION,
        SIGN_MULTIPLIER,
        ACCNAME,
        ACCDES,
        SOURCE_DB,
        IS_OVERDUE,
        FORECASTED_CF,
        HAS_RECEIPT,
        0 AS INVOICE_IS_LINKED_TO_CF,
        TOTPRICE AS INVOICE_TOTPRICE,
        TOTKEREN AS INVOICE_TOTKEREN,
        TOTMAAM AS INVOICE_TOTMAAM


    FROM FORECAST_CF
    WHERE HAS_RECEIPT = 0

)

/* תוצאה סופית */
SELECT
    PROJECT_NAME,
    INVOICE_NUM,
    CURDATE,
    FNCDATE,
    BALDATE,
    RECEIPT_NUM,
    RINCIPALVATCODE,
    RINCIPALVATDES,
    PEREXTRACTION,
    TOTPRICE,
    TOTKEREN,
    TOTMAAM,
    CLASSIFICATION,

    TOTPRICE * SIGN_MULTIPLIER AS TOTPRICE_TAZRIM,
    TOTKEREN * SIGN_MULTIPLIER AS TOTKEREN_TAZRIM,
    TOTMAAM * SIGN_MULTIPLIER AS TOTMAAM_TAZRIM,

    ACCNAME,
    ACCDES,
    SOURCE_DB,
    IS_OVERDUE,
    FORECASTED_CF,
    HAS_RECEIPT,
    INVOICE_TOTPRICE,
    INVOICE_TOTKEREN,
    INVOICE_TOTMAAM

FROM ALL_CASHFLOW