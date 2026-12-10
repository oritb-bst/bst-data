--מסך פרטי חוזים MEDR_PORDERDETAIL (קבלן)
SELECT
    PROJDOCNO          as PROJECT_NAME,
	SUPNAME            as SUP_NAME,
    MED_TYPE,
    MED_ORIGCONTNAME   as ORIG_CONT_NAME, --מספר חוזה מקורי
    CURDATE,
    ORDNAME            as ORDER_NAME,
    MEDR_SECTION       as SECTION,
    MEDR_SECDES        as SECTION_DES,
    PARTNAME           as PART_NAME,
    TQUANT             as QUANTITY,
    BUD_SUBCHAPTERNAME as SUB_CHAPTER_NAME,
    BUD_SUBTOPICNAME   as SUB_TOPIC_NAME,
    TUNITNAME          as UNIT_NAME,
    MED_CONT_PRICE     as CONTRACT_UNIT_PRICE,
    QPRICE             as TOTAL_PRICE,
	SOURCE_DB 
FROM {{ ref('MEDR_PORDERDETAIL_J') }}