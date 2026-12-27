WITH CASHFLOW AS (
    SELECT distinct --זמני עד שתהיה טעינה בADF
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

        CASE
            WHEN CASHFLOWCLASSIFDES = 'תקבול' THEN 'הכנסות'
            ELSE 'הוצאות'
        END AS CF_DIRECTION,

        ACCNAME,
        ACCDES,
        SOURCE_DB,
        NULL AS IS_OVERDUE,
        'N' AS FORECASTED_CF,
        NULL AS HAS_RECEIPT

    FROM {{ ref('ZCBS_PAYMENTRECEIPT_J') }}
),

INVOICES_RAW AS (
    SELECT
        PROJECT_NAME,
        INVOICE_NAME,
        INVOICE_DATE,
        PAYDATE,
        BALDATE,
        TOTPRICE,
        QPRICE,
        DEBIT,
        SUPNAME,
        SOURCE_DB,
        FINAL,
        IS_CANCELED,
        'חשבוניות ספק מרכזות' AS CLASSIFICATION
    FROM {{ ref('PINVOICEITEMS_SUBFORM_STG') }}

    UNION ALL

    SELECT
        PROJECT_NAME,
        INVOICE_NAME,
        INVOICE_DATE,
        PAYDATE,
        BALDATE,
        TOTPRICE,
        QPRICE,
        DEBIT,
        SUPNAME,
        SOURCE_DB,
        FINAL,
        IS_CANCELED,
        'חשבוניות ספק' AS CLASSIFICATION
    FROM {{ ref('YINVOICEITEMS_SUBFORM_STG') }}

    UNION ALL

    SELECT
        PROJECT_NAME,
        INVOICE_NAME,
        INVOICE_DATE,
        PAYDATE,
        BALDATE,
        TOTPRICE,
        QPRICE,
        DEBIT,
        CUSTNAME AS SUPNAME,
        SOURCE_DB,
        FINAL,
        IS_CANCELED,
        'חשבוניות מרכזות' AS CLASSIFICATION
    FROM {{ ref('CINVOICEITEMS_SUBFORM_STG') }}
),

-- סיכום שורות החשבונית: שורה אחת לכל חשבונית + פרויקט
INVOICES_GROUPED AS (
    SELECT
        PROJECT_NAME,
        INVOICE_NAME,
        SOURCE_DB,
        CLASSIFICATION,
        CASE
            WHEN CLASSIFICATION = 'חשבוניות מרכזות' THEN 'הכנסות'
            ELSE 'הוצאות'
        END AS CF_DIRECTION,
        DEBIT,
        SUPNAME,
        FINAL,
        IS_CANCELED,
        MAX(INVOICE_DATE) AS INVOICE_DATE,
        MAX(PAYDATE) AS PAYDATE,
        MAX(BALDATE) AS BALDATE,
        SUM(TOTPRICE) AS TOTPRICE,
        SUM(QPRICE) AS QPRICE
    FROM INVOICES_RAW
    GROUP BY
        PROJECT_NAME,
        INVOICE_NAME,
        SOURCE_DB,
        CLASSIFICATION,
        DEBIT,
        SUPNAME,
        FINAL,
        IS_CANCELED
),

-- חשבונית + פרויקט שיש להם תנועה בפועל
RECEIPT_KEYS AS (
    SELECT DISTINCT
        INVOICE_NUM,
        SOURCE_DB,
        PROJECT_NAME,
        CF_DIRECTION
    FROM CASHFLOW
    WHERE INVOICE_NUM IS NOT NULL
),

INVOICES AS (
    SELECT
        inv.*,

        -- סכומים להשוואה מול התנועות בפועל
        inv.TOTPRICE *
            CASE WHEN inv.DEBIT = 'D' THEN 1 ELSE -1 END
            AS INVOICE_TOTPRICE,

        inv.QPRICE *
            CASE WHEN inv.DEBIT = 'D' THEN 1 ELSE -1 END
            AS INVOICE_TOTKEREN,

        (inv.TOTPRICE - inv.QPRICE) *
            CASE WHEN inv.DEBIT = 'D' THEN 1 ELSE -1 END
            AS INVOICE_TOTMAAM,

        CASE
            WHEN rk.INVOICE_NUM IS NOT NULL THEN 1
            ELSE 0
        END AS HAS_RECEIPT,

        CASE
            WHEN inv.PAYDATE IS NOT NULL
             AND inv.PAYDATE < CURRENT_DATE()
            THEN 1
            ELSE 0
        END AS IS_OVERDUE,

        -- סימן לתזרים: הכנסה בפלוס, הוצאה במינוס, זיכוי הפוך
        CASE WHEN inv.DEBIT = 'D' THEN 1 ELSE -1 END
        * CASE WHEN inv.CF_DIRECTION = 'הכנסות' THEN 1 ELSE -1 END
            AS SIGN_MULTIPLIER

    FROM INVOICES_GROUPED inv

    LEFT JOIN RECEIPT_KEYS rk
        ON rk.INVOICE_NUM = inv.INVOICE_NAME
       AND rk.SOURCE_DB = inv.SOURCE_DB
       AND rk.CF_DIRECTION = inv.CF_DIRECTION
       AND rk.PROJECT_NAME IS NOT DISTINCT FROM inv.PROJECT_NAME
),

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

    -- שורה אחת לכל מפתח, כדי שתשלום לא יוכפל
    LEFT JOIN (
        SELECT
            INVOICE_NAME,
            SOURCE_DB,
            PROJECT_NAME,
            CF_DIRECTION,
            SUM(INVOICE_TOTPRICE) AS INVOICE_TOTPRICE,
            SUM(INVOICE_TOTKEREN) AS INVOICE_TOTKEREN,
            SUM(INVOICE_TOTMAAM) AS INVOICE_TOTMAAM
        FROM INVOICES
        WHERE HAS_RECEIPT = 1
        GROUP BY INVOICE_NAME, SOURCE_DB, PROJECT_NAME, CF_DIRECTION
    ) inv
        ON cf.INVOICE_NUM = inv.INVOICE_NAME
       AND cf.SOURCE_DB = inv.SOURCE_DB
       AND cf.CF_DIRECTION = inv.CF_DIRECTION
       AND cf.PROJECT_NAME IS NOT DISTINCT FROM inv.PROJECT_NAME
),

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
        QPRICE AS TOTKEREN,
        TOTPRICE - QPRICE AS TOTMAAM,

        CLASSIFICATION,
        CF_DIRECTION,
        SIGN_MULTIPLIER,
        SUPNAME AS ACCNAME,
        NULL AS ACCDES,
        SOURCE_DB,
        IS_OVERDUE,
        'Y' AS FORECASTED_CF,
        HAS_RECEIPT,

        INVOICE_TOTPRICE,
        INVOICE_TOTKEREN,
        INVOICE_TOTMAAM

    FROM INVOICES
    WHERE FINAL = 'Y'
      AND IS_CANCELED IS NULL
),

ALL_CASHFLOW AS (
    -- תנועות בפועל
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
        CF_DIRECTION,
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

    -- חשבוניות לתחזית שאין להן תקבול בפועל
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
        CF_DIRECTION,
        SIGN_MULTIPLIER,
        ACCNAME,
        ACCDES,
        SOURCE_DB,
        IS_OVERDUE,
        FORECASTED_CF,
        HAS_RECEIPT,
        0 AS INVOICE_IS_LINKED_TO_CF,
        INVOICE_TOTPRICE,
        INVOICE_TOTKEREN,
        INVOICE_TOTMAAM

    FROM FORECAST_CF
    WHERE HAS_RECEIPT = 0
),

CASHFLOW_CHECK AS (
    SELECT
        *,

        -- סכום החשבונית
        MAX(INVOICE_TOTPRICE) OVER (
            PARTITION BY INVOICE_NUM, SOURCE_DB, PROJECT_NAME, CF_DIRECTION
        ) AS INVOICE_TOTAL,

        -- סכום הקרן בחשבונית
        MAX(INVOICE_TOTKEREN) OVER (
            PARTITION BY INVOICE_NUM, SOURCE_DB, PROJECT_NAME, CF_DIRECTION
        ) AS INVOICE_KEREN,

        -- סך התקבולים בפועל כולל סימן
        SUM(
            CASE
                WHEN FORECASTED_CF = 'N'
                THEN COALESCE(TOTPRICE, 0)
                ELSE 0
            END
        ) OVER (
            PARTITION BY INVOICE_NUM, SOURCE_DB, PROJECT_NAME, CF_DIRECTION
        ) AS RECEIPTS_TOTAL,

        -- סך הקרן שהתקבלה בפועל כולל סימן
        SUM(
            CASE
                WHEN FORECASTED_CF = 'N'
                THEN COALESCE(TOTKEREN, 0)
                ELSE 0
            END
        ) OVER (
            PARTITION BY INVOICE_NUM, SOURCE_DB, PROJECT_NAME, CF_DIRECTION
        ) AS RECEIPTS_KEREN

    FROM ALL_CASHFLOW
)

SELECT
    *,

    TOTPRICE * SIGN_MULTIPLIER AS TOTPRICE_TAZRIM,
    TOTKEREN * SIGN_MULTIPLIER AS TOTKEREN_TAZRIM,
    TOTMAAM * SIGN_MULTIPLIER AS TOTMAAM_TAZRIM,

    CASE
        WHEN INVOICE_TOTAL IS NULL THEN 1
        WHEN RECEIPT_NUM IS NULL THEN 1
        WHEN ABS(INVOICE_TOTAL - RECEIPTS_TOTAL) <= 1
         AND ABS(INVOICE_KEREN - RECEIPTS_KEREN) <= 1
        THEN 0
        ELSE 1
    END AS IS_INVOICE_EXCEPTION,

    CASE
    WHEN INVOICE_TOTAL IS NULL
    THEN 'ללא חשבונית'

    WHEN RECEIPT_NUM IS NULL AND CLASSIFICATION = 'חשבוניות מרכזות'
    THEN 'ללא תקבול'

    WHEN RECEIPT_NUM IS NULL
    THEN 'ללא תשלום'

    WHEN ABS(INVOICE_TOTAL - RECEIPTS_TOTAL) <= 1
     AND ABS(INVOICE_KEREN - RECEIPTS_KEREN) <= 1
    THEN 'תקין'

    WHEN ABS(INVOICE_KEREN - RECEIPTS_KEREN) > 1
     AND ABS(INVOICE_TOTAL - RECEIPTS_TOTAL) <= 1
    THEN
        CASE
            WHEN CLASSIFICATION = 'תקבול'
            THEN 'תקבול קרן לא תקין'
            ELSE 'תשלום קרן לא תקין'
        END

    WHEN ABS(INVOICE_KEREN - RECEIPTS_KEREN) <= 1
     AND ABS(INVOICE_TOTAL - RECEIPTS_TOTAL) > 1
    THEN
        CASE
            WHEN CLASSIFICATION = 'תקבול'
            THEN 'תקבול מעמ לא תקין'
            ELSE 'תשלום מעמ לא תקין'
        END

    ELSE 'אין התאמה'
END AS INVOICE_EXCEPTION_REASON

FROM CASHFLOW_CHECK