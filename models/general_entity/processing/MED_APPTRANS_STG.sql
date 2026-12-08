--מסך נכד חשבון חלקי מזמין >> סכומים מאושרים חשבון חלקי >> חלוקה לסעיפים
select
    SECTION   as SECTION_NUMBER,
    SECDES    as SECTION_DES,
    QPRICE_TO as CUM_AMOUNT_AFTER_DISCOUNT,
    QPRICE_TO_BD as CUM_AMOUNT_BEFORE_DISCOUNT,
    DOC       as PROJECT_ID,
    PROJDOCNO as PROJECT_NAME,
    TRY_TO_DATE('01/' || MED_EXEMONTH, 'DD/MM/YY') as EXECUTION_DATE,
    case
    when regexp_count(SECTION, '\\.') = 3
    then SPLIT_PART(SECTION, '.', 2) else null end as SUB_CHAPTER_NAME,
    --SPLIT_PART(SECTION, '.', 2) AS SUB_CHAPTER_NAME,
	SOURCE_DB
from {{ ref ('MED_APPTRANS_SUBFORM_J') }}