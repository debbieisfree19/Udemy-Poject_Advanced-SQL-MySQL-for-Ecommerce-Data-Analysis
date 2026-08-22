-- 1. Product level sales analysis
-- January 04, 2013
/*Plan to launch a new product, need analyze current flagship product
Request: pull monthly trends to date for number of sales, total revenue, toatla margin generated*/

select
	year(created_at) as yr,
    month(created_at) as mo,
    count(distinct order_id) as number_of_sales,
    sum(price_usd) as total_revenue,
    sum(price_usd - cogs_usd) as total_margin
from orders
where created_at < '2013-01-04'
group by
	year(created_at),
    month(created_at);
    
-- 2. Product launch sales analysis
-- April 05, 2013
/* Lanunched second product on January 6th
Request: Want to see monthly order volume, overall conversion rates, revenue per session,
and a breakdown of sales by product, since April 1, 2012*/

select
	year(w.created_at) as yr,
    month(w.created_at) as mo,
    count(distinct w.website_session_id) as sessions,
    count(distinct o.order_id) as orders,
    count(distinct o.order_id)/count(distinct w.website_session_id) as conv_rate,
    sum(o.price_usd)/count(distinct w.website_session_id) as revenue_per_session,
    count(distinct case when primary_product_id =1 then order_id else null end) as product_one_orders,
    count(distinct case when primary_product_id =2 then order_id else null end) as product_two_orders
from website_sessions w left join orders o
on w.website_session_id = o.website_session_id
where w.created_at < '2013-04-05'
and w.created_at > '2012-04-01'
group by 1,2;
/* Comment: CR and GMV improved over time,
if the growth since January due to new product launch or just a continuation of
overall business improvements*/

-- 3. Product-level website pathing
-- April 06,2013
/*have a new product, thinking about user path and conversion funnel.
=> look at sessions which hit the /products page and see where they went next
Request: pull clickthrough rates from /products since the new product launch 
on January 6th 2013, by product, and compare to the 3 months leading up to launch as a baseline*/
use mavenfuzzyfactory;
-- Step 1: finding the /products pageviews we care about
create temporary table product_pageviews
select
	website_session_id,
    website_pageview_id,
    created_at,
    case
		when created_at < '2013-01-06' then 'A. Pre_Product_2'
        when created_at >= '2013-01-06' then 'B. Post_Product_2'
        else 'uh oh...check logic'
	end as time_period
from website_pageviews
where created_at < '2013-04-06'
and created_at > '2012-10-06'
and pageview_url='/products';
	
-- Step 2: find the next pageview id that occurs after the product pageview
create temporary table sessions_w_next_pageview_id
select 
	pp.time_period,
    pp.website_session_id,
    min(p.website_pageview_id) as min_next_pageview_id
from product_pageviews pp left join website_pageviews p
on p.website_session_id = pp.website_session_id
and p.website_pageview_id > pp.website_pageview_id
group by 1,2;
    
-- Step 3: find the pageview_url associated with any applicable next pageview id
create temporary table sessions_w_next_pageview_url
select
	snp.time_period,
    snp.website_session_id,
    p.pageview_url as next_pageview_url
from sessions_w_next_pageview_id snp left join website_pageviews p
on p.website_pageview_id = snp.min_next_pageview_id;

select distinct next_pageview_url from sessions_w_next_pageview_url;

-- Step 4: summarize the data and analyze the pre vs post periods
select
	time_period,
    count(distinct website_session_id) as sessions,
    count(distinct case when next_pageview_url is not null then website_session_id else null end) as w_next_pg,
    count(distinct case when next_pageview_url is not null then website_session_id else null end)/count(distinct website_session_id) as pct_w_next_pg,
    count(distinct case when next_pageview_url = '/the-original-mr-fuzzy' then website_session_id else null end) as to_mrfuzzy,
    count(distinct case when next_pageview_url = '/the-original-mr-fuzzy' then website_session_id else null end)/count(distinct website_session_id) as pct_to_mrfuzzy,
    count(distinct case when next_pageview_url = '/the-forever-love-bear' then website_session_id else null end) as to_lovebear,
    count(distinct case when next_pageview_url = '/the-forever-love-bear' then website_session_id else null end)/count(distinct website_session_id) as pct_to_lovebear
from sessions_w_next_pageview_url
group by time_period;

/*Comment: The percent of /products pageviews that clicked to Mr.Fuzzzy has gone down
after the launch of Love Bear, but the overall click rate hase gone up.
=> We should probably look at the conversion funnels for each product individually*/

-- 4. Building product-level conversion funnels
-- April 10, 2014
/* Look at two products since Januaray 6th, analyze conversion funnels from each product page to conversion
=> Request: Compared between the two conversion funnels, for all website traffic*/

-- Step 1: select all pageviews for relevant sessions
-- Step 2: figure out which pageview urls to look for
-- Step 3: pull all pageviews and identify the funnels stesps
-- Step 4: create the session-level conversion funnel view
-- Step 5: aggregate the data to assess funnel performance
use mavenfuzzyfactory;

create temporary table sessions_seeing_product_pages
select 
	website_session_id,
    website_pageview_id,
    pageview_url as product_page_seen
from website_pageviews
where created_at < '2013-04-10'
and created_at > '2013-01-06'
and pageview_url in ('/the-original-mr-fuzzy','/the-forever-love-bear');

-- finding the right pageview_urls to build the funnels
select distinct
	p.pageview_url
from sessions_seeing_product_pages spp left join website_pageviews p
on p.website_session_id = spp.website_session_id
and p.website_pageview_id > spp.website_pageview_id;

-- we'll look at the inner querry first to look over the pageview-level results
-- then, turn it into a subquery and make it the summary with flags
create temporary table session_product_level_made_it_flags
select
	website_session_id,
    case
		when product_page_seen = '/the-original-mr-fuzzy' then 'mrfuzzy'
        when product_page_seen = '/the-forever-love-bear' then 'lovebear'
        else 'oh, check logic'
	end as product_seen,
    max(cart_page) as cart_made_it,
    max(shipping_page) as shipping_made_it,
    max(billing_page) as billing_made_it,
    max(thankyou_page) as thankyou_made_it
from(
select
	spp.website_session_id,
    spp.product_page_seen,
    case when pageview_url = '/cart' then 1 else 0 end as cart_page,
    case when pageview_url = '/shipping' then 1 else 0 end as shipping_page,
    case when pageview_url = '/billing-2' then 1 else 0 end as billing_page,
    case when pageview_url = '/thank-you-for-your-order' then 1 else 0 end as thankyou_page
from sessions_seeing_product_pages spp left join website_pageviews p
on p.website_session_id = spp.website_session_id
and p.website_pageview_id > spp.website_pageview_id
order by spp.website_session_id, p.created_at
) as pageview_level
group by
	website_session_id,
    case
		when product_page_seen = '/the-original-mr-fuzzy' then 'mrfuzzy'
        when product_page_seen = '/the-forever-love-bear' then 'lovebear'
        else 'oh, check logic'
	end ;
    
-- final output part 1
select
	product_seen,
    count(distinct website_session_id) as sessions,
    count(distinct case when cart_made_it = 1 then website_session_id else null end) as to_cart,
    count(distinct case when shipping_made_it = 1 then website_session_id else null end) as to_shipping,
    count(distinct case when billing_made_it = 1 then website_session_id else null end) as to_billing,
    count(distinct case when thankyou_made_it = 1 then website_session_id else null end) as to_thankyou
from session_product_level_made_it_flags
group by product_seen;

-- final output part 2 - click rates
select
	product_seen,
    count(distinct case when cart_made_it = 1 then website_session_id else null end)/count(distinct website_session_id) as product_page_click_rt,
    count(distinct case when shipping_made_it = 1 then website_session_id else null end)/count(distinct case when cart_made_it = 1 then website_session_id else null end) as cart_click_rt,
    count(distinct case when billing_made_it = 1 then website_session_id else null end)/count(distinct case when shipping_made_it = 1 then website_session_id else null end) as shipping_click_rt,
    count(distinct case when thankyou_made_it = 1 then website_session_id else null end)/count(distinct case when billing_made_it = 1 then website_session_id else null end) as billing_click_rt
from session_product_level_made_it_flags
group by product_seen;

/* Comment: 
- Adding a second product increased overall CTR from the /product page
- Love Bear has a better click rate to the /cart page
=> The second product was great, should add a third?*/

-- 5. Cross-sell analysis
-- November 22, 2013
/* On September 25th implemented the option to add a 2nd product while on the /cart page.
Request: Compare the month befere vs after the change, want to see CTR from the /cart page,
Avg Products per Order, AOV, and overall revenue per /cart page view*/

-- Step 1: Identify the relevant /cart page views and their sessions
-- Step 2: See which of those /cart sessions click through to the shipping page
-- Step 3: Find the orders associated with the /cart sessions. Analyze products purchased, AOV
-- Step 4: Aggregate and analyze a summary of our findings
create temporary table sessions_seeing_cart
select 
	case
		when created_at < '2013-09-25' then 'A.Pre_Cross_Sell'
        when created_at >= '2013-01-06' then 'B.Post_Cross_Sell'
        else 'oh, check logic'
	end as time_period,
    website_session_id as cart_session_id,
    website_pageview_id as cart_pageview_id
from website_pageviews
where created_at between '2013-08-25' and '2013-10-25'
and pageview_url = '/cart';

create temporary table cart_sessions_seeing_another_page
select
	ssc.time_period,
    ssc.cart_session_id,
    min(p.website_pageview_id) as pv_id_after_cart
from sessions_seeing_cart ssc left join website_pageviews p
on p.website_session_id = ssc.cart_session_id
and p.website_pageview_id > ssc.cart_pageview_id
group by
	ssc.time_period,
    ssc.cart_session_id
having
	min(p.website_pageview_id) is not null;

create temporary table pre_post_sessions_orders    
select
	time_period,
    cart_session_id,
    order_id,
    items_purchased,
    price_usd
from sessions_seeing_cart ssc join orders o
on ssc.cart_session_id = o.website_session_id;

-- first, we'll look at this select statement
-- then we'll turn it into a subquery
select
	ssc.time_period,
    ssc.cart_session_id,
    case when cssap.cart_session_id is not null then 0 else 1 end as clicked_to_another_page,
    case when ppso.order_id is null then 0 else 1 end as placed_order,
    ppso.items_purchased,
    ppso.price_usd
from sessions_seeing_cart ssc 
left join cart_sessions_seeing_another_page cssap on ssc.cart_session_id = cssap.cart_session_id
left join pre_post_sessions_orders ppso on ssc.cart_session_id = ppso.cart_session_id
order by
	cart_session_id;
    
select
	time_period,
    count(distinct cart_session_id) as cart_sessions,
    sum(clicked_to_another_page) as clickthroughs,
    sum(clicked_to_another_page)/count(distinct cart_session_id) as cart_ctr,
    -- sum(placed_order) as orders_placed,
    -- sum(items_purchased_ as products_purchased,
    sum(items_purchased)/sum(placed_order) as products_per_order,
    -- sum(price_usd) as revenue,
    sum(price_usd)/sum(placed_order) as aov,
    sum(price_usd)/count(distinct cart_session_id) as rev_per_cart_session
from(
select
	ssc.time_period,
    ssc.cart_session_id,
    case when cssap.cart_session_id is null then 0 else 1 end as clicked_to_another_page,
    case when ppso.order_id is null then 0 else 1 end as placed_order,
    ppso.items_purchased,
    ppso.price_usd
from sessions_seeing_cart ssc 
left join cart_sessions_seeing_another_page cssap on	ssc.cart_session_id = cssap.cart_session_id
left join pre_post_sessions_orders ppso on ssc.cart_session_id = ppso.cart_session_id
order by cart_session_id
) as full_data
group by time_period;

/*Comment: 
- The CTR from the /cart page didn't go down
- products per oders, aov, revenue per /cart session are all up slightly since the cross-sell feature was added*/

-- 6. Product portfolio expansion
-- January 12, 2014
/* on December 12 2013, launched a third product targeting the birthday gift market (Birthday Bear)
Request: Comapre the month before vs after, in terms of conversion rate, aov, products per order, 
revenue per session?*/

select 
	case
		when w.created_at < '2013-12-12' then 'A.Pre_Birthday_Bear'
        when w.created_at >= '2013-12-12' then 'B.Post_Birthday_Bear'
        else 'oh, check logic'
	end as time_period,
    count(distinct w.website_session_id) as sessions,
    count(distinct o.order_id) as orders,
    count(distinct o.order_id)/count(distinct w.website_session_id) as conv_rate,
    sum(o.price_usd) as total_revenue,
    sum(o.items_purchased) as total_products_sold,
    sum(o.price_usd)/count(distinct o.order_id) as average_order_value,
    sum(o.items_purchased)/count(distinct o.order_id) as products_per_order,
    sum(o.price_usd)/count(distinct w.website_session_id) as revenue_per_session

from website_sessions w left join orders o
on o.website_session_id = w.website_session_id
where w.created_at between '2013-11-12' and '2014-01-12'
group by 1;

/* Comment: all critical metrics have improved since launching third product
=> increasing ad spend, also considering adding a fourth product*/

-- 7. Analyzing Product Refund Rates
-- October 15, 2014
/* Quality issues => replaced defective products on September 16, 2014
Request: Pull monthly product refund rates, by product, and confirm quality issues are fixed?*/

select
	year(oi.created_at) as yr,
    month(oi.created_at) as mo,
    count(distinct case when product_id = 1 then oi.order_item_id else null end) as p1_orders,
    count(distinct case when product_id = 1 then oir.order_item_id else null end)
		/count(distinct case when product_id = 1 then oi.order_item_id else null end) as p1_refund_rt,
    count(distinct case when product_id = 2 then oi.order_item_id else null end) as p2_orders,
    count(distinct case when product_id = 2 then oir.order_item_id else null end)
		/count(distinct case when product_id = 2 then oi.order_item_id else null end) as p2_refund_rt,
	count(distinct case when product_id = 3 then oi.order_item_id else null end) as p2_orders,
    count(distinct case when product_id = 3 then oir.order_item_id else null end)
		/count(distinct case when product_id = 3 then oi.order_item_id else null end) as p3_refund_rt,
        count(distinct case when product_id = 4 then oi.order_item_id else null end) as p2_orders,
    count(distinct case when product_id = 4 then oir.order_item_id else null end)
		/count(distinct case when product_id = 4 then oi.order_item_id else null end) as p4_refund_rt
from order_items oi left join order_item_refunds oir
on oi.order_item_id = oir.order_item_id
where oi.created_at < '2014-10-15'
group by 1,2;

/* Comment: refund rates for Mr.Fuzzy did go down after the initial improvements in September 13,
but refund rates were terrible in August and September, as expected (13-14%)*
However, the new supplier is doing much better, and the other products look okay too*/

