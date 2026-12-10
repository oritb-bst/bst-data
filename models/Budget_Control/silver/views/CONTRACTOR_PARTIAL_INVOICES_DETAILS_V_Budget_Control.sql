--מסך חשבון חלקי קבלן >> פרטי חשבון MED_TRANSORDER_P_SUBFORM
select
    PROJECT_NAME         as "מספר פרויקט",
    PARTIAL_INVOICE_NAME as "מספר חשבון חלקי קבלן",
    CURDATE              as "Date",
    SUP_NAME             as "מספר ספק",
    SECTION              as "מספר סעיף/פרק",
    SECTION_DES          as "תיאור סעיף/פרק",
    UNIT_NAME            as "יחידה",
    PART_NAME            as "מק""ט",
    CONTRACT_QUANTITY    as "כמות חוזה",
    CURRENT_QUANTITY     as "כמות נוכחית",
    CONTRACT_UNIT_PRICE  as "מחיר ליחידה מחוזה",
    CURRENT_AMOUNT       as "סכום לתקופה נוכחית",
    SUB_CHAPTER_NAME     as "מספר תת פרק",
    SUB_TOPIC_NAME       as "מספר משאב",
    CUM_QUANTITY         as "כמות מצטברת",
    CUM_AMOUNT           as "סכום מצטבר",
    t.SOURCE_DB          as "חברה"
from {{ ref('CONTRACTOR_PARTIAL_INVOICES_DETAILS_STG') }} t

{{ join_valid_projects('PROJECT_NAME', 't.SOURCE_DB') }}