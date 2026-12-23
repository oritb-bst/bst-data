--דוח של מירי - ריכוז הכנסות בפרויקט
with revenue_estimate as (
    select *
    from {{ ref('REVENUE_ESTIMATE_REPORT_V_Budget_Control') }}
),

-- 1. סיכום אומדנים ותקציבים לפי פרויקט וחודש
income_components as (
    select
        "חברה",
        "מספר פרויקט",
        "Date",
        sum(case when "מרכיבי אומדן הכנסות" = 'חוזה פאושלי' then coalesce("מעודכן", 0) else 0 end) as "תקציב חוזה פאושלי",
        sum(case when "מרכיבי אומדן הכנסות" = 'בונוס מוסכם' then coalesce("מעודכן", 0) else 0 end) as "תקציב בונוס מוסכם",
        sum(case when "מרכיבי אומדן הכנסות" = 'אומדן ללא שיוך מפורט - תת פרק 97' then coalesce("אומדן נוכחי", 0) else 0 end) as "אומדן 97 נוכחי",
        sum(case when "מרכיבי אומדן הכנסות" = 'אומדן ללא שיוך מפורט - תת פרק 97' then coalesce("אומדן קודם", 0) else 0 end) as "אומדן 97 קודם",
        count_if("מרכיבי אומדן הכנסות" = 'אומדן ללא שיוך מפורט - תת פרק 97') as "כמות שורות ללא שיוך 97"
    from revenue_estimate
    group by 1, 2, 3
),

-- 2. הבאת התקציבים מחודש הבקרה הקודם
income_components_with_prev as (
    select
        *,
        lag("תקציב חוזה פאושלי") over (partition by "חברה", "מספר פרויקט" order by "Date") as "תקציב חוזה פאושלי קודם",
        lag("תקציב בונוס מוסכם") over (partition by "חברה", "מספר פרויקט" order by "Date") as "תקציב בונוס מוסכם קודם"
    from income_components
),

-- 3. זיהוי המקרים שבהם נבצע פיצול של תת פרק 97
split_97 as (
    select
        *,
        0 as "דגל פיצול 97"
    from income_components_with_prev
),

-- 4. שיוך מחדש של אומדני ההכנסות
income_summary as (
    select
        r."חברה",
        r."מספר פרויקט",
        r."Date",
        case when r."מרכיבי אומדן הכנסות" = 'התייקרות בפועל' then 'התייקרות מצטברת'
             when r."מרכיבי אומדן הכנסות" = 'התייקרות על היתרה' then 'התייקרות על היתרה (מדד ידוע)'
        else r."מרכיבי אומדן הכנסות" end as "נושא",
        -- חישוב היקף
        coalesce(r."אומדן נוכחי", 0) +
        case when s."דגל פיצול 97" = 1 then case
                    when r."מרכיבי אומדן הכנסות" = 'חוזה פאושלי'
                        then s."תקציב חוזה פאושלי"
                    when r."מרכיבי אומדן הכנסות" = 'בונוס מוסכם'
                        then s."תקציב בונוס מוסכם"
                    when r."מרכיבי אומדן הכנסות" = 'עבודות נוספות וחריגים'
                        then s."אומדן 97 נוכחי"
                             - s."תקציב חוזה פאושלי"
                             - s."תקציב בונוס מוסכם"
                    else 0 end else 0 end as "היקף",
        -- חישוב אומדן קודם
        coalesce(r."אומדן קודם", 0) +
        case
            when s."דגל פיצול 97" = 1 then
                case
                    when r."מרכיבי אומדן הכנסות" = 'חוזה פאושלי'
                        then coalesce(
                            s."תקציב חוזה פאושלי קודם",
                            s."תקציב חוזה פאושלי")

                    when r."מרכיבי אומדן הכנסות" = 'בונוס מוסכם'
                        then coalesce(
                            s."תקציב בונוס מוסכם קודם",
                            s."תקציב בונוס מוסכם")

                    when r."מרכיבי אומדן הכנסות" = 'עבודות נוספות וחריגים'
                        then s."אומדן 97 קודם"
                             - coalesce(
                                 s."תקציב חוזה פאושלי קודם",
                                 s."תקציב חוזה פאושלי"
                             )
                             - coalesce(
                                 s."תקציב בונוס מוסכם קודם",
                                 s."תקציב בונוס מוסכם")
                    else 0
                end
            else 0
        end as "דוח קודם"
    from revenue_estimate r

    left join split_97 s
        on r."חברה" = s."חברה"
        and r."מספר פרויקט" = s."מספר פרויקט"
        and r."Date" = s."Date"

    -- הסרת האומדן ללא שיוך רק כאשר בוצע פיצול
    where not (
        coalesce(s."דגל פיצול 97", 0) = 1
        and r."מרכיבי אומדן הכנסות" =
            'אומדן ללא שיוך מפורט - תת פרק 97'
 )),

-- 5. חישוב השינוי וסדר המיון של הדוח החדש
final_result as (
    select
        "חברה",
        "מספר פרויקט",
        "Date",
        "נושא",
        "היקף",
        "דוח קודם",
        "היקף" - "דוח קודם" as "גידול/קיטון",
        case
            when "נושא" = 'חוזה פאושלי' then 1
            when "נושא" = 'בונוס מוסכם' then 2
            when "נושא" = 'עבודות נוספות וחריגים' then 3
            when "נושא" = 'התייקרות מצטברת' then 4
            when "נושא" = 'התייקרות על היתרה (מדד ידוע)' then 5
            when "נושא" = 'קיזוז ביטוח (0.75%)' then 6
            when "נושא" = 'שינויי דיירים' then 7
            else 99
        end as "סדר מיון"
    from income_summary
),

-- 6. משיכת נתוני חשבון חלקי מזמין - חלוקה לסעיפים
partial_account as (
    select *
    from {{ ref('MAZMIN_PARTIAL_INVOICES_SECTIONS_V_Budget_Control') }}
    where "Date" is not null
),

-- 7. רשימת חודשי הבקרה לכל פרויקט
report_months as (
    select distinct
        "חברה",
        "מספר פרויקט",
        "Date"
    from final_result
),

-- 8. מציאת תאריך החשבון האחרון נכון לחודש הבקרה
latest_account_date as (
    select
        r."חברה",
        r."מספר פרויקט",
        r."Date",
        max(p."Date") as "תאריך חשבון אחרון"
    from report_months r

    left join partial_account p
        on r."חברה" = p."חברה"
        and r."מספר פרויקט" = p."מספר פרויקט"
        and p."Date" < dateadd(month, 1, r."Date")

    group by 1, 2, 3
),


-- 9. סיווג סעיפי החשבון לפי נושאי הדוח
partial_account_classified as (
    select
        r."חברה",
        r."מספר פרויקט",
        r."Date",
        p."מספר סעיף/פרק",
        p."תיאור סעיף/פרק",
        case when trim(p."תיאור סעיף/פרק") = 'התייקרות מצטברת'                                      then 'התייקרות מצטברת'
             when p."תיאור סעיף/פרק" like '%קיזוז ידני%'                                             then 'קיזוז ידני מזמין'
             when p."תיאור סעיף/פרק" like '%ביטוח%' or p."תיאור סעיף/פרק" like '%מת"י%'
              or p."תיאור סעיף/פרק" like '%מכון התקנים%' or p."תיאור סעיף/פרק" like '%עגורן%'
              or p."תיאור סעיף/פרק" like '%קיזוז חוזי%' or p."תיאור סעיף/פרק" like '%קיזוז מזמין%' then 'קיזוז חוזי מזמין'
             when p."תיאור סעיף/פרק" like '%מקדמ%'                                                    then 'מקדמות והחזרי מקדמות'
             when p."תיאור סעיף/פרק" like '%עכבון%' or p."תיאור סעיף/פרק" like '%עיכבון%'           then 'עיכבונות'
             when p."תיאור סעיף/פרק" like '%בונוס מוסכם%'                                            then 'בונוס מוסכם'
             when p."תיאור סעיף/פרק" like '%שירותי קבלן ראשי%'                                       then 'שירותי קבלן ראשי'
             when p."תיאור סעיף/פרק" like '%עבודות נוספות%'                                          then 'עבודות נוספות וחריגים'
             when p."תיאור סעיף/פרק" like '%שינויי דיירים%'                                          then 'שינויי דיירים'
             when p."תיאור סעיף/פרק" like '%פאושל%'                                                   then 'חוזה פאושלי'
            else 'חשבון ללא שיוך מפורט' end as "נושא",
        coalesce(p."סכום מצטבר לפני הנחה", 0) / 1000.0 as "ח-ן מאושר"
    from latest_account_date r

    inner join partial_account p
        on r."חברה" = p."חברה"
        and r."מספר פרויקט" = p."מספר פרויקט"
        and r."תאריך חשבון אחרון" = p."Date"
),

-- 10. סיכום חשבון מאושר לפי נושא
approved_income_summary as (
    select
        "חברה",
        "מספר פרויקט",
        "Date",
        "נושא",
        sum("ח-ן מאושר") as "ח-ן מאושר"
    from partial_account_classified

    group by 1, 2, 3, 4
),

-- 11א. סיכום האומדנים לפני החיבור לחשבון המאושר
estimate_summary as (
    select
        "חברה",
        "מספר פרויקט",
        "Date",
        "נושא",
        sum("היקף") as "היקף",
        sum("דוח קודם") as "דוח קודם",
        sum("גידול/קיטון") as "גידול/קיטון"
    from final_result
    group by 1, 2, 3, 4
),

-- 11ב. חיבור האומדן לחשבון המאושר
income_with_approved as (
    select
        coalesce(r."חברה", a."חברה") as "חברה",
        coalesce(r."מספר פרויקט", a."מספר פרויקט") as "מספר פרויקט",
        coalesce(r."Date", a."Date") as "Date",
        coalesce(r."נושא", a."נושא") as "נושא",
        coalesce(r."היקף", 0) as "היקף",
        coalesce(a."ח-ן מאושר", 0) as "ח-ן מאושר",
        coalesce(r."דוח קודם", 0) as "דוח קודם",
        coalesce(r."גידול/קיטון", 0) as "גידול/קיטון",
        case
            when coalesce(r."נושא", a."נושא") = 'חוזה כמויות למדידה' then 1
            when coalesce(r."נושא", a."נושא") = 'חוזה פאושלי' then 2
            when coalesce(r."נושא", a."נושא") = 'גידול/קיטון בכמויות למדידה' then 3
            when coalesce(r."נושא", a."נושא") = 'בונוס מוסכם' then 4
            when coalesce(r."נושא", a."נושא") = 'שירותי קבלן ראשי' then 5
            when coalesce(r."נושא", a."נושא") = 'עבודות נוספות וחריגים' then 6
            when coalesce(r."נושא", a."נושא") = 'התייקרות מצטברת' then 7
            when coalesce(r."נושא", a."נושא") = 'התייקרות על היתרה (מדד ידוע)' then 8
            when coalesce(r."נושא", a."נושא") = 'קיזוז ידני מזמין' then 9
            when coalesce(r."נושא", a."נושא") = 'קיזוז חוזי מזמין' then 10
            when coalesce(r."נושא", a."נושא") = 'הפרשי מחירים' then 11
            when coalesce(r."נושא", a."נושא") = 'קיזוז ביטוח (0.75%)' then 12
            when coalesce(r."נושא", a."נושא") = 'קיזוז ביטוח (1.2%)' then 13
            when coalesce(r."נושא", a."נושא") = 'קיזוז ביטוח ללא אחוז מזוהה' then 14
            when coalesce(r."נושא", a."נושא") = 'קיזוז בדיקות מת"י' then 15
            when coalesce(r."נושא", a."נושא") = 'קיזוז בגין שכירות עגורן' then 16
            when coalesce(r."נושא", a."נושא") = 'שינויי דיירים' then 17
            when coalesce(r."נושא", a."נושא") = 'מקדמות והחזרי מקדמות' then 18
            when coalesce(r."נושא", a."נושא") = 'עיכבונות' then 19
            else 99
        end as "סדר מיון"
    from estimate_summary r

    full outer join approved_income_summary a
        on r."חברה" = a."חברה"
        and r."מספר פרויקט" = a."מספר פרויקט"
        and r."Date" = a."Date"
        and r."נושא" = a."נושא"
),

-- 12. חישוב יתרה ואחוז ששולם
income_summary_final as (
    select
        "חברה",
        "מספר פרויקט",
        "Date",
        "סדר מיון",
        "נושא",
        "היקף",
        "ח-ן מאושר",
        coalesce("היקף", 0) - coalesce("ח-ן מאושר", 0) as "יתרה",
        coalesce("ח-ן מאושר" / nullif("היקף", 0),0) as "אחוז ששולם",
        "דוח קודם",
        "גידול/קיטון"
    from income_with_approved
)

select *
from income_summary_final
order by
    "חברה",
    "מספר פרויקט",
    "Date",
    "סדר מיון"