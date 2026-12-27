--חשבוניות ספק
select
    IV         as id,
    IVNUM      as INVOICE_NAME,
    PROJDOCNO  as PROJECT_NAME,
    IVDATE     as INVOICE_DATE,
    QPRICE,
    DISPRICE,
    TOTPRICE,
    CALPRICE,
    KLINE,
    STORNOFLAG as IS_CANCELED,
    CUSTNAME,
    FINAL,
    STATDES    as INVOICE_STATUS,
    ORDNAME    as ORDER_NAME,
    DEBIT,
    DOCNO,
    DETAILS,
    UDATE,
    SOURCE_DB,
    PAYDATE, 
    BALDATE,
    IFF(FINAL IS NULL, 'N', FINAL) as FINALFLAG,
    IFF(STORNOFLAG IS NULL, 'N', STORNOFLAG) as STORNOFLAG
from {{ ref ('CINVOICEITEMS_SUBFORM_J') }}



