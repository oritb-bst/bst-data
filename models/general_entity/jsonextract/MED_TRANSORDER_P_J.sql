--מסך חשבון חלקי קבלן >> פרטי חשבון
select
    -- שדות הבן
    sub.value:MED_SECTION::string         as MED_SECTION,
    sub.value:MED_SECDES::string          as MED_SECDES,
    sub.value:TUNITNAME::string           as TUNITNAME,
    sub.value:PARTNAME::string            as PARTNAME,
    sub.value:MED_ORIG_QUANT_UPD::float   as MED_ORIG_QUANT_UPD,
    sub.value:TQUANT::float               as TQUANT,
    sub.value:MED_ORIG_PRICE_BD::float    as MED_ORIG_PRICE_BD,
    sub.value:MED_QPRICE_BD::float        as MED_QPRICE_BD,
    sub.value:BUD_SUBCHAPTERNAME::string  as BUD_SUBCHAPTERNAME,
    sub.value:BUD_SUBTOPICNAME::string    as BUD_SUBTOPICNAME,
    sub.value:MED_QUANT_TO::float         as MED_QUANT_TO,
    sub.value:MED_QPRICE_TO::float        as MED_QPRICE_TO,
    -- שדות האב
    item.value:CURDATE::date              as CURDATE,
    item.value:PROJDOCNO::varchar         as PROJDOCNO,
    item.value:DOCNO::varchar             as DOCNO,
    item.value:SUPNAME::string            as SUPNAME,
--    item.value:DOC::number                as DOC,
--    item.value:DOCPROJ::number            as DOCPROJ,
    -- חברת מקור
    SOURCE_DB::string                     as SOURCE_DB
from {{ source('json', 'MED_DOCRETENTION_SUBFORM') }},
lateral flatten(input => DATA) item,
lateral flatten(input => item.value:MED_TRANSORDER_P_SUBFORM) sub