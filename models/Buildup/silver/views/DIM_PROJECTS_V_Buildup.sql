--DOCUMENTS_p
select
    t.DOCNO as "מספר פרויקט",
    DOC     as "פרויקט_ID",
    PROJDES as "שם פרויקט",
    PROJMANG     as "שם מנהל פרויקט",
    PROJTYPECODE as "קוד סוג פרויקט",
    PROJTYPEDES  as "תאור סוג פרויקט",
    BSA_SIZESUM  as "סך הכל מטר רבוע לפרויקט",
    BSA_APARTSUM as "מספר יחידות דיור",
    STATDES      as "סטטוס פרויקט",
    t.SOURCE_DB  as "חברה"
from {{ ref('DIM_PROJECTS_STG') }} t

{{ join_valid_projects_buildup('t.DOCNO', 't.SOURCE_DB') }}*/