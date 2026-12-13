--מסך פרטי חוזים MEDR_PORDERDETAIL (קבלן)
SELECT
    PROJECT_NAME     as "מספר פרויקט",
	SUP_NAME         as "מספר ספק",
    MED_TYPE         as "סוג חוזה",
    ORIG_CONT_NAME   as "מספר חוזה מקורי",
    CURDATE          as "Date",
    ORDER_NAME       as "מספר הזמנה",
    SUB_CHAPTER_NAME as "מספר תת פרק",
    SUB_TOPIC_NAME   as "מספר משאב",
    SECTION          as "מספר סעיף/פרק - חוזה קבלן",
    SECTION_DES      as "תיאור סעיף/פרק - חוזה קבלן",
    PART_NAME        as "מק""ט - חוזה קבלן",
    QUANTITY         as "כמות חוזה קבלן",
    UNIT_NAME        as "יחידה - חוזה קבלן",
    CONTRACT_UNIT_PRICE as "מחיר ליחידה מחוזה - חוזה קבלן",
    TOTAL_PRICE         as "סכום מצטבר - חוזה קבלן",
    t.SOURCE_DB         as "חברה"
FROM {{ ref('CONTRACTOR_CONTRACTS_DETAILS_STG') }} t

{{ join_valid_projects('PROJECT_NAME', 't.SOURCE_DB') }}