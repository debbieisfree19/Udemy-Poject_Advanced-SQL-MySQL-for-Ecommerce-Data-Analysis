use mavenfuzzyfactory;
-- 1. Analyzing Channel Portfolios
/* 2012-11-29 x Launched a second paid search channel, bsearch, around august 22.
Question: pull weekly trended session volume, then compare to gsearch nonbrand*/

select 
	yearweek(created_at) as yrwk,
    min(date(created_at)) as week_start_date,
    count(distinct website_session_id) as total_sessions,
    count(distinct case when utm_source = 'gsearch' then website_session_id else null end) as gsearch_sessions,
    count(distinct case when utm_source = 'bsearch' then website_session_id else null end) as bsearch_sessions
from website_sessions
where created_at > '2012-08-22'
and created_at < '2012-11-29'
and utm_campaign = 'nonbrand'
group by yearweek(created_at);

-- 2. Comparing Channel Characteristics
/* 2012-30-11 x bsearch nonbrand, percentage of traffic coming on Mobile, compare that to gsearch,
data from 22.08*/

select 
	utm_source,
    count(distinct w.website_session_id) as sessions,
    count(distinct case when device_type = 'mobile' then w.website_session_id else null end) as mobile_sessions,
    count(distinct case when device_type = 'mobile' then w.website_session_id else null end)/
		count(distinct w.website_session_id) as pct_mobile
from website_sessions w
where created_at > '2012-08-22'
and created_at < '2012-11-30'
and utm_campaign = 'nonbrand'
group by utm_source;

-- 3. Cross-Channel Bid Optimization - 
/* 2012-12-01 x Should bsearch nonbrand have the same bid as gsearch?
Question: Pull nonbrand conversion rates from session to order for gsearch and bsearch, 
and slide the data by device type?, data from 22.08 - 18.09 */

select 
	w.device_type,
    w.utm_source,
    count(distinct w.website_session_id) as sessions,
    count(distinct o.order_id) as orders,
    count(distinct o.order_id)/count(distinct w.website_session_id) as conversion_rate
from website_sessions w left join orders o
on o.website_session_id = w.website_session_id
where w.created_at > '2012-08-22'
and w.created_at < '2012-09-19'
and w.utm_campaign = 'nonbrand'
group by 1,2;

/* Next action: the channels don't perform identically, we should differentiate our bids
in order to optimize our overall paid marketing budget
=> bid down bsearch based on its under-performance*/

-- 4. Analyzing Channel Portfolio Trends
/* 22-12-2012 x bid down bsearch nonbrand on 02.12
Request: 
- pull weekly session volume for gsearch and bsearch nonbrand, broken down by device, since November 4th
- include a comparison metric to show bsearch as a percent of gsearch for each device*/

select
	-- yearweek(created_at) as year_week,
    min(date(created_at)) as week_start_date,
    count(distinct case when  utm_source = 'gsearch' and device_type = 'desktop' then website_session_id else null end) as g_dtop_sessions,
    count(distinct case when utm_source = 'bsearch' and device_type = 'desktop' then website_session_id else null end) as b_dtop_sessions,
	count(distinct case when utm_source = 'bsearch' and device_type='desktop' then website_session_id else null end)/
		count(distinct case when utm_source = 'gsearch' and device_type = 'desktop' then website_session_id else null end) as b_pct_of_g_dtop,
	count(distinct case when  utm_source = 'gsearch' and device_type = 'mobile' then website_session_id else null end) as g_mob_sessions,
    count(distinct case when utm_source = 'bsearch' and device_type = 'mobile' then website_session_id else null end) as b_mob_sessions,
	count(distinct case when utm_source = 'bsearch' and device_type='mobile' then website_session_id else null end)/
		count(distinct case when utm_source = 'gsearch' and device_type = 'mobile' then website_session_id else null end) as b_pct_of_g_mob
from website_sessions 
where created_at > '2012-11-04'
and created_at < '2012-12-22'
and utm_campaign = 'nonbrand'
group by yearweek(created_at);

/*Comment: 
- bsearch traffic dropped off a bid after the bid down
- gsearch was down two after Black Friday & Cyber Monday, but bsearch dropped more.*/

-- 5. Analyzing Direct Traffic
/* 2012-12-23 x investor ask if we're building any momentum with our brand
or if we'll need to keep relying on paid traffic
Request: pull organic search, direct type in, and paid brand search sessions by month, 
show sessions as a % of paid search nonbrand?*/
select 
	year(created_at) as yr,
    month(created_at) as mo,
    count(distinct case when channel_group = 'paid_nonbrand' then website_session_id else null end) as nonbrand,
    count(distinct case when channel_group = 'paid_brand' then website_session_id else null end) as brand,
    count(distinct case when channel_group = 'paid_brand' then website_session_id else null end)/
		count(distinct case when channel_group = 'paid_nonbrand' then website_session_id else null end) as brand_pct_of_nonbrand,
	count(distinct case when channel_group = 'direct_type_in' then website_session_id else null end) as direct,
    count(distinct case when channel_group = 'direct_type_in' then website_session_id else null end)/
		count(distinct case when channel_group = 'paid_nonbrand' then website_session_id else null end) as direct_pct_of_nonbrand,
	count(distinct case when channel_group = 'organic_search' then website_session_id else null end) as organic,
    count(distinct case when channel_group = 'organic_search' then website_session_id else null end)/
		count(distinct case when channel_group = 'paid_nonbrand' then website_session_id else null end) as organic_pct_of_nonbrand
from (
select
	website_session_id,
    created_at,
    case
		when utm_source is null and http_referer in ('https://www.gsearch.com',
        'https://www.bsearch.com') then 'organic_search'
        when utm_campaign = 'nonbrand' then 'paid_nonbrand'
        when utm_campaign = 'brand' then 'paid_brand'
        when utm_source is null and http_referer is null then 'direct_type_in'
        end as channel_group
	from website_sessions
    where created_at < '2012-12-23'
) as sessions_w_channel_group
group by 1,2;

/*Comment: not only brand but direct, and organic volumes growing, but they are growing as a percentage
of paid traffic volume*/





