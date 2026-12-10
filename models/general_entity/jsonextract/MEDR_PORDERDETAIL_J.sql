--מסך פרטי חוזים MEDR_PORDERDETAIL (קבלן) - מסך שטוח
select
    item.value:SUPNAME::string             as SUPNAME,
    item.value:CDES::string                as CDES,
    item.value:MED_TYPE::string            as MED_TYPE,
    item.value:MED_ORIGCONTNAME::string    as MED_ORIGCONTNAME,
    item.value:CURDATE::date               as CURDATE,
    item.value:ORDNAME::string             as ORDNAME,
    item.value:PROJDOCNO::string           as PROJDOCNO,
    item.value:MEDR_SECTION::string        as MEDR_SECTION,
    item.value:MEDR_SECDES::string         as MEDR_SECDES,
    item.value:PARTNAME::string            as PARTNAME,
    item.value:TQUANT::float               as TQUANT,
    item.value:BUD_SUBCHAPTERNAME::string  as BUD_SUBCHAPTERNAME,
    item.value:BUD_SUBCHAPTERDES::string   as BUD_SUBCHAPTERDES,
    item.value:BUD_SUBTOPICNAME::string    as BUD_SUBTOPICNAME,
    item.value:BUD_SUBTOPICDES::string     as BUD_SUBTOPICDES,
    item.value:TUNITNAME::string           as TUNITNAME,
    item.value:MED_CONT_PRICE::float       as MED_CONT_PRICE,
    item.value:QPRICE::float               as QPRICE,
    SOURCE_DB::string                      as SOURCE_DB
from {{ source('json', 'MEDR_PORDERDETAIL') }},
lateral flatten(input => DATA) item