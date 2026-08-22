-- 1. Identifying Repeat Visitors
-- November 01,2014
/* If customers have repeat sessions, they may be more valuable
Request: pull data on how many of website visitors comback for another session? 2014 to date is good*/

-- Step 1: Identify the relevant new sessions
-- Step 2: User the user_id values form Step 1 to find any repeat sessions those users had
-- Step 3: Analyze the data at the user level (how many sessions did each user have?)
-- Step 4: Aggregate the user-level analysis to generate your behavioral analysis
create temporary table sessions_w_repeats
select
	new_sessions.user_id,
    new_sessions.website_session_id as new_session_id,
    w.website_session_id as repeat_session_id
from
(
select
	user_id,
    website_session_id
from website_sessions
where created_at < '2014-11-01'
and created_at >= '2014-01-01'
and is_repeat_session = 0
) as new_sessions left join website_sessions w
on w.user_id = new_sessions.user_id
and w.is_repeat_session = 1 -- was a repeat session
and w.website_session_id > new_sessions.website_session_id -- session was later than new session
and w.created_at < '2014-11-01' -- the date of the assignment
and w.created_at >= '2014-01-01'; -- prescribed date range in assignment

select
	repeat_sessions,
    count(distinct user_id) as users
from
(
select
	user_id,
    count(distinct new_session_id) as new_sessions,
    count(distinct repeat_session_id) as repeat_sessions
from sessions_w_repeats
group by 1
order by 3 desc
) as user_level
group by 1;

/*Comment: A fair number of customers do come back to our site after the first session*/

-- 2. Analyzing time to repeat
-- November 03, 2014
/* Understand about the minium. maxium, and avarage time between the first 
and second session, analyzing 2014 to date*/
-- Step 1: Identify the relevant new sessions
-- Step 2: Use the user_id values from step 1 to find any repeat sessions those users had
-- Step 3: Find the created_at times for the first and second sessions
-- Step 4: Find the differences between first and second sessions at a user level
-- Step 5: Aggregate the user level data to find the average, min, max
create temporary table sessions_w_repeats_for_time_diff
select
	new_sessions.user_id,
    new_sessions.website_session_id as new_session_id,
    new_sessions.created_at as new_session_created_at,
    w.website_session_id as repeat_session_id,
    w.created_at as repeat_session_created_at
from (
select
	user_id,
    website_session_id,
    created_at
from website_sessions
where created_at < '2014-11-03' 
and created_at >= '2014-01-01'
and is_repeat_session = 0 -- new session only
) as new_sessions
left join website_sessions w
on w.user_id = new_sessions.user_id
and w.is_repeat_session = 1 -- was a repeat session
and w.website_session_id > new_sessions.website_session_id
and w.created_at < '2014-11-03' 
and w.created_at >= '2014-01-01';


create temporary table users_first_to_second
select
	user_id,
    datediff(second_session_created_at, new_session_created_at) as days_first_to_second_session
from (
select
	user_id,
    new_session_id,
    new_session_created_at,
    min(repeat_session_id) as second_session_id,
    min(repeat_session_created_at) as second_session_created_at
from sessions_w_repeats_for_time_diff
where repeat_session_id is not null
group by 1,2,3
) as first_second;

-- final ouput:
select
	avg(days_first_to_second_session) as avg_days_first_to_second,
    min(days_first_to_second_session) as min_days_first_to_second,
    max(days_first_to_second_session) as max_days_first_to_second
from users_first_to_second;

/*Comment: good to see repeat visitors came back about a month later*/

-- 3. Analyzing repeat channel behaviour
-- November 05, 2014
-- Want to know the channels customers comeback through
-- Request: comparing new vs repeat sessions by channel, pull 2014 to date
select
	case 
		when utm_source is null and http_referer in ('https://www.gsearch.com','https://www.bsearch.com') then 'organic_search'
        when utm_campaign = 'nonbrand' then 'paid_nonbrand'
        when utm_campaign ='brand' then 'paid_brand'
        when utm_source is null and http_referer is null then 'direct_type_in'
        when utm_source = 'socialbook' then 'paid_social'
	end as channel_group,
	-- utm_source,
    -- utm_campaign,
    -- http_referer,
    count(case when is_repeat_session = 0 then website_session_id else null end) as new_sessions,
    count(case when is_repeat_session = 1 then website_session_id else null end) as repeat_sessions
from website_sessions
where created_at < '2014-11-05'
and created_at >= '2014-01-01'
group by 1
order by 2 asc;

-- Comment: customer mainly combeack to vistis through organic search, direct type-in, and paid brand
-- Only 1/3 comethrough paid channel, and brand clicks are cheaper than nonbrand => not paying much for these

-- 4. Analyzing new & repeat conversion rates
-- November 08, 2014
-- Request: Do a comparison of converson rates and revenue per sessions vs new sessions, from 2014 year to date
use mavenfuzzyfactory;
select
	is_repeat_session,
    count(distinct w.website_session_id) as sessions,
    count(distinct o.order_id)/count(distinct w.website_session_id) as conv_rate,
    sum(price_usd)/count(distinct w.website_session_id) as rev_per_session
from website_sessions w left join orders o
on w.website_session_id = o.website_session_id
where w.created_at < '2014-11-08'
and w.created_at >= '2014-01-01'
group by 1;

-- Comment: repeat sessions are more likely to convert, and produce more revenue per session
