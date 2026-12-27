--חשבוניות ספק
select
    IVNUM      as INVOICE_NAME,
    PROJDOCNO  as PROJECT_NAME,
    IVDATE     as INVOICE_DATE,
    QPRICE,--     as QNT_BEFORE_DISCOUNT,
    DISPRICE,
    KLINE,
    TOTPRICE,
    CALPRICE,
    STORNOFLAG as IS_CANCELED,
    SUPNAME,
    FINAL,
    STATDES    as INVOICE_STATUS,
    ORDNAME    as ORDER_NAME,
    DEBIT,
    DOCNO,
    UDATE,
    SOURCE_DB,
    PAYDATE, 
    BALDATE
from {{ ref ('YINVOICEITEMS_SUBFORM_J') }}


