use mavenfuzzyfactory;

-- ANALYZING TRAFFIC SOURCES

-- 1. Finding Top Traffic Source: utm_source, campaign, domain
select * from website_sessions;

create view v_session as
select utm_source, utm_campaign, http_referer, count(distinct website_session_id) as sessions
from website_sessions
where created_at < '2012-04-12'
group by utm_source, utm_campaign, http_referer
order by sessions desc;
select * from v_session;
-- Top traffic: utm_source(gsearch), utm_campaign(nonbrand)
-- Next steps: Drill deeper into gsearch nonbrand campaign traffic to explore potential optimization opportunities

-- 2. Traffic source conversion rates: calculate CVR from sessions to orders => should be > 4%
select * from orders;

select count(distinct w.website_session_id) as sessions, count(distinct o.order_id) as orders, 
count(distinct o.order_id)/count(distinct w.website_session_id) as conversion_rates
from website_sessions w left join orders o
on w.website_session_id = o.website_session_id
where w.utm_source = 'gsearch'
and w.utm_campaign = 'nonbrand'
and w.created_at < '2012-04-14'; 

-- CVR = 0.0288 => below the 4% threshold => dial down search bids
-- Next steps: 
-- > Monitor the impact of bid reductions 
-- > Analyze perfomance trending by device type in order to refine biding strategy

-- 3. Traffic Source Trending: bid down gsearch nonbrand, now pull its trended session volume by week, to see if the bid changed have caused volume to drop?
select * from website_sessions;

select year(created_at), week(created_at), min(date(created_at)) as week_start_date,
count(distinct website_session_id) as session_volume
from website_sessions
where created_at < '2012-05-10'
and utm_source = 'gsearch'
and utm_campaign='nonbrand'
group by 1,2;

-- => gsearch nonbrand is fairly sensitive to bid changes
-- Next steps:
-- > Continue to monitor volume levels
-- > Think about how we could make the campaigns more efficient so that we can increase volume again

-- 4. Bid Optimization for Paid Traffic: use site on mobile but the UX was not great => pull CVR by device type
select * from website_sessions;
select w.device_type, count(distinct w.website_session_id) as sessions, count(distinct o.order_id) as orders,
count(distinct o.order_id)/count(distinct w.website_session_id) as CVR
from website_sessions w left join orders o
on w.website_session_id = o.website_session_id
where w.utm_source = 'gsearch'
and w.utm_campaign = 'nonbrand'
and w.created_at < '2012-05-11'
group by w.device_type;

-- => CVR desktop (0.0373) > CVR mobile (0.0096) => Increase bids on desktop
-- Next steps:
-- > Analyze volume by device type to see if the bid changes make a material impact
-- > Continue to look for ways to optimize campaigns

-- 5. Trending w/Granular Segments: bid up gsearch nonbrand desktop => pull weekly trends for both desktop and mobile (2012-04-15)
select 
year(created_at), 
week(created_at), 
min(date(created_at)) as week_start_date, 
count(distinct case when device_type='mobile' then website_session_id else null end) as mobile_session,
count(distinct case when device_type='desktop' then website_session_id else null end) as desktop_session
from website_sessions
where utm_source = 'gsearch'
and utm_campaign='nonbrand'
and created_at between '2012-04-15' and '2012-06-09'
group by 1,2;

-- => desktop looking increasing thanks to bid changes 13/5 (403) - 3/6 (582)
-- Next steps: 
-- > Continue to monitor device-level volume and be aware of the impact bid levels has
-- > Continue to monitor conversion perfomance at the device level to optimize spend

