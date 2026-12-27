--בטבלה זו נעשית טעינה אינקרמנטלית - יש תנאי בטבלת ניהול רק שבוע אחרון
--חשבוניות ספק מרכזות - ברמת שורת חשבונית
SELECT
    item.value:IVNUM::string          AS IVNUM,
    sub.value:KLINE::int              AS KLINE,
    sub.value:BUD_DOCNO::string       AS PROJDOCNO,
    item.value:IVDATE::date           AS IVDATE,
    sub.value:QPRICE::float           AS QPRICE,
    item.value:DISPRICE::float        AS DISPRICE,
    sub.value:TOTPRICE::float         AS TOTPRICE,
    item.value:CALPRICE::float        AS CALPRICE,
    item.value:STORNOFLAG::string     AS STORNOFLAG,
    item.value:SUPNAME::string        AS SUPNAME,
    item.value:FINAL::string          AS FINAL,
    item.value:STATDES::string        AS STATDES,
    item.value:ORDNAME::string        AS ORDNAME,
    item.value:DEBIT::string          AS DEBIT,
    item.value:DOCNO::string          AS DOCNO,
    item.value:ZBST_UDATE::timestamp  AS UDATE,
    item.value:PAYDATE::date          AS PAYDATE,
    item.value:BALDATE::date          AS BALDATE,
    src.SOURCE_DB::string             AS SOURCE_DB
FROM {{ source('json', 'PINVOICEITEMS_SUBFORM') }} src,
LATERAL FLATTEN(input => src.DATA) item,
LATERAL FLATTEN(input => item.value:PINVOICEITEMS_SUBFORM, outer => true) sub