use mavenfuzzyfactory;

/*November 27, 2012*/

/*1.Gsearch seems to be the biggest driver of our business. Could you pull monthly
trends for gsearch sessions and orders so that we can showcase the growth there*/
select * from orders;
select * from website_sessions;

select 
      year(w.created_at) as yr,
      month(w.created_at) as mth,
	  count(distinct w.website_session_id) as sessions,
      count(distinct o.order_id) as orders,
      count(distinct o.order_id)/count(distinct w.website_session_id) as cvr
from website_sessions w left join orders o
on w.website_session_id = o.website_session_id
where w.created_at < '2012-11-27'
and w.utm_source = 'gsearch'
group by 1,2;

/*2. Next, it would be great to see a similar monthly trend for Gsearch, but this time splitting out nonbrand
and brand campaigns seperately. I am wondering if brand is picking up at all. If so, this is a good story to tell.*/

select 
	year(w.created_at) as yr,
    month(w.created_at) as mth,
    count(distinct case when w.utm_campaign = 'nonbrand' then w.website_session_id else null end) as nb_session,
    count(distinct case when w.utm_campaign = 'nonbrand' then o.order_id else null end) as nb_orders,
    count(distinct case when w.utm_campaign = 'brand' then w.website_session_id else null end) as b_session,
    count(distinct case when w.utm_campaign = 'brand' then o.order_id else null end) as b_orders
from website_sessions w left join orders o
on w.website_session_id = o.website_session_id
where w.created_at < '2012-11-27'
and w.utm_source = 'gsearch'
group by 1,2;

/*3. While we're on Gsearch, could you dive into nonbrand, and pull monthly sessions and orders split
by device type? I want to flex our analytical muscles a little and show the board we really know our traffic sources.*/
select * from website_sessions;
select * from orders;
select 
	year(w.created_at),
    month(w.created_at),
    count(distinct case when w.device_type = 'mobile' then w.website_session_id else null end) as mobile_session,
	count(distinct case when w.device_type = 'mobile' then o.order_id else null end) as mobile_order,
    count(distinct case when w.device_type = 'desktop' then w.website_session_id else null end) as desktop_session,
    count(distinct case when w.device_type = 'desktop' then o.order_id else null end) as desktop_order
from website_sessions w left join orders o
on w.website_session_id = o.website_session_id
where w.created_at < '2012-11-27'
and w.utm_source = 'gsearch'
and w.utm_campaign = 'nonbrand'
group by 1,2;

/*4. I'm worried that one of our more pessimistic board members may be concerned about the large
% of traffic from Gsearch. Can you pull monthly trends for Gsearch, alongside monthly trends for each
of our other channels?*/

-- first, finding the various utm sources and refers to see the traffic we're getting
use mavenfuzzyfactory;
select * from website_sessions;

select distinct utm_source, utm_campaign, http_referer
from website_sessions
where created_at <'2012-11-27';

select
	year(w.created_at) as yr,
    month(w.created_at) as mth,
    count(distinct case when w.utm_source ='gsearch' then w.website_session_id else null end) as gsearch_paid_traffic,
    count(distinct case when w.utm_source ='bsearch' then w.website_session_id else null end) as bsearch_paid_traffic,
    count(distinct case when w.utm_source is null and w.http_referer is not null then w.website_session_id else null end) as organic_traffic,
    count(distinct case when w.utm_source is null and w.http_referer is null then w.website_session_id else null end) as direct_type_in_session
from website_sessions w left join orders o
on w.website_session_id = o.website_session_id
where w.created_at < '2012-11-27'
group by 1,2;

/*5. I would like to the story of our website performance improvements over the course of the
first 8 months. Could you pull session to order conversion rates, by month?*/

select 
	year(w.created_at) as yr,
    month(w.created_at) as mth,
    count(distinct w.website_session_id) as sessions,
    count(distinct o.order_id) as orders,
    count(distinct o.order_id)/count(distinct w.website_session_id) as conversion_rate
from website_sessions w left join orders o
on w.website_session_id = o.website_session_id
where w.created_at < '2012-11-27'
group by 1,2;

/*6.For the gsearch lander test, please estimate the revenue that test earned us,
(Hint: look at the increase in CVR from the test (Jun 19 - Jul 28), and use
nonbrand sessions and revenue since then to calculate incremental value)*/
select * from website_pageviews;

select min(website_pageview_id) as first_pagview
from website_pageviews
where pageview_url = '/lander-1'; 
 -- 23504
 
Create temporary table first_test_pageviews
select
	p.website_session_id, 
    min(p.website_pageview_id) as first_pageview
from website_pageviews p join website_sessions w
on p.website_session_id = w.website_session_id
and w.created_at < '2012-07-28'
and p.website_pageview_id >= 23504
and utm_source = 'gsearch'
and utm_campaign = 'nonbrand'
group by 1;

create temporary table nbrand_test_sessions_w_landing_pages
select 
	fp.website_session_id,
    p.pageview_url as landing_page
from first_test_pageviews fp left join website_pageviews p
on fp.first_pageview = p.website_pageview_id
where p.pageview_url in ('/home','/lander-1');

create temporary table nbrand_test_sessions_w_orders
select 
	nb.website_session_id, 
    nb.landing_page,
    o.order_id as order_id
from  nbrand_test_sessions_w_landing_pages nb left join orders o
on nb.website_session_id = o.website_session_id;

-- to find the different between conversion rates
select 
	landing_page,
    count(distinct website_session_id) as sessions,
    count(distinct order_id) as orders,
	count(distinct order_id)/count(distinct website_session_id) as conversion_rate
from nbrand_test_sessions_w_orders
group by 1;
-- 0.0319 for /home vs 0.0406 for /lander-1
-- 0.0087 additional orders per session

-- finding the most recent pageview for gsearch nonbrand where the trafic was sent to /home
select 
	max(w.website_session_id) as most_recent_gsearch_nonbrand_home_pageview
from website_sessions w left join website_pageviews p
on w.website_session_id = p.website_session_id
where utm_source = 'gsearch'
and utm_campaign = 'nonbrand'
and pageview_url = '/home'
and w.created_at < '2012-11-27';

-- max website_session_id = 17145

select
	count(website_session_id) as session_since_test
from website_sessions
where created_at <'2012-11-27'
and website_session_id > 17145
and utm_source = 'gsearch'
and utm_campaign = 'nonbrand';

-- 22972 website sessions since the tesst
-- x .0087 incremental conversion = 200 incremental orders since 7/29
-- rougly 4 months, so rougly 50 extra orders per month. Not bad

/* 7. For the landing page test you analyzed previous, it would be great to show a full
conversion funnel from each of the two pages to orders. You can usse the same time 
period you analyzed last time (jun 19 - jul 28).*/

create temporary table session_level_made_it_flagged
select
	website_session_id,
    max(homepage) as saw_homepage,
    max(custom_lander) as saw_custom_lander,
    max(products_page) as product_made_it,
    max(mrfuzzy_page) as mrfuzzy_made_it,
    max(cart_page) as cart_made_it,
    max(shipping_page) as shipping_made_it,
    max(billing_page) as billing_made_it,
    max(thankyou_page) as thankyou_made_it
from(
select 
	w.website_session_id,
    p.pageview_url,
	-- p.created_at as pageview_created_at,
    case when pageview_url = '/home' then 1 else 0 end as homepage,
	case when pageview_url = '/lander-1' then 1 else 0 end as custom_lander,
    case when pageview_url = '/products' then 1 else 0 end as products_page,
    case when pageview_url = '/the-original-mr-fuzzy' then 1 else 0 end as mrfuzzy_page,
    case when pageview_url = '/cart' then 1 else 0 end as cart_page,
    case when pageview_url = '/shipping' then 1 else 0 end as shipping_page,
    case when pageview_url = '/billing' then 1 else 0 end as billing_page,
    case when pageview_url = '/thank-you-for-your-order' then 1 else 0 end as thankyou_page
from website_sessions w left join website_pageviews p
on w.website_session_id = p.website_session_id
where w.utm_source = 'gsearch'
and w.utm_campaign = 'nonbrand'
and w.created_at <'2012-07-28'
and  w.created_at > '2012-06-19'
order by 
	w.website_session_id,
    p.created_at
) as pageview_level
group by website_session_id;

-- then this wwould produce the final output, part 1
select
	case
		when saw_homepage = 1 then 'saw_homepage'
        when saw_custom_lander = 1 then 'saw_custom_lander'
        else 'check logic!'
	end as segment,
    count(distinct website_session_id) as sessions,
    count(distinct case when product_made_it = 1 then website_session_id else null end) as to_products,
    count(distinct case when mrfuzzy_made_it = 1 then website_session_id else null end) as to_mrfuzzy,
    count(distinct case when cart_made_it = 1 then website_session_id else null end) as to_cart,
    count(distinct case when shipping_made_it = 1 then website_session_id else null end) as to_shipping,
    count(distinct case when billing_made_it = 1 then website_session_id else null end) as to_billing,
    count(distinct case when thankyou_made_it = 1 then website_session_id else null end) as to_thankyou
from session_level_made_it_flagged
group by 1;

/* 8. I'd love for you to quantify the impact of our billing test, as well. Please analyze the lift 
generated from the test (Sep 10 - Nov 10), in terms of revenue per billing page session, 
and then pull the number of billing page sessions for the past month to understand monthly impact alter*/

select
	billing_version_seen,
    count(distinct website_session_id) as sessions,
    sum(price_usd)/count(distinct website_session_id) as revenue_per_billing_page_seen
from(
select
	p.website_session_id,
    p.pageview_url as billing_version_seen,
    o.order_id,
    o.price_usd
from website_pageviews p left join orders o
on o.website_session_id = p.website_session_id
where p.created_at > '2012-09-10'
and p.created_at < '2012-11-10'
and p.pageview_url in ('/billing','/billing-2')
) as billing_pageviews_and_order_data
group by 1;

-- $22.83 revenue per billing page seen for the old version
-- $31.34 for new version
-- lift: $8.51

select
	count(website_session_id) as billing_sessions_past_month
from website_pageviews p
where p.pageview_url in ('/billing','/billing-2')
and created_at between '2012-10-27' and '2012-11-27'
-- 1,194 billing sessions past month
-- lift: $8.51 per billing session
-- value of billing test: $10,160 over the past month










