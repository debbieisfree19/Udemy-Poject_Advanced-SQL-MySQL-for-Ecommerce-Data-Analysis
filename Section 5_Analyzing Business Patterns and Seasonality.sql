use mavenfuzzyfactory;
-- 1. Analyzing seasonality
-- 2013-01-02
/* Take a look at 2012's monthly and weekly volume patterns to see if there are any seasonal
trends should be planned for in 2013
=> Pull session volume and order volume*/
select
	year(w.created_at) as yr,
    week(w.created_at) as wk,
    min(date(w.created_at)) as week_start,
    count(distinct w.website_session_id) as sessions,
    count(distinct o.order_id) as orders
from website_sessions w left join orders o
on w.website_session_id = o.website_session_id
where w.created_at < '2013-01-01'
group by 1,2;

/*Comment: grew steadily all year, and saw significant volume around the holiday months (BF, CM)
=> think about customer support and inventory management in 2013*/

-- 2. Analyzing business patterns
-- 2013-01-05
/* Considering adding live chat support to the website
=> Analyze the average website session volume, by hour of day and by day week. Date rage: Sep 15 - Nov 15, 2012*/
use mavenfuzzyfactory;
select 
	hr,
    -- round(avg(website_sessions),1) as avg_sessions,
    round(avg(case when wkday = 0 then website_sessions else null end),1) as mon,
    round(avg(case when wkday = 1 then website_sessions else null end),1) as tues,
    round(avg(case when wkday = 2 then website_sessions else null end),1) as weds,
	round(avg(case when wkday = 3 then website_sessions else null end),1) as thurs,
    round(avg(case when wkday = 4 then website_sessions else null end),1) as fri,
    round(avg(case when wkday = 5 then website_sessions else null end),1) as sat,
    round(avg(case when wkday = 6 then website_sessions else null end),1) as sunday
from (
select
	date(created_at) as created_at,
    weekday(created_at) as wkday,
    hour(created_at) as hr,
    count(distinct website_session_id) as website_sessions
from website_sessions
where created_at between '2012-09-15' and '2012-11-15'
group by 1,2,3
) as daily_hour_sessions
group by 1;

/* => 10 sessions per hour per employee staffed
=> plan on one support staff around the clock and then 2 staff from 8am-5pm Monday to Friday.*/
