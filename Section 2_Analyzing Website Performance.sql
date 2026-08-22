-- ANALYZING TOP WEBSITE PAGES AND ENTRY PAGES
-- Website content analysis is about understanding which pages are seen the most by your users,
-- to identify where to focus on improving your business

-- 1. Finding Top Website Pages: most-viewed website pages, ranked by session volume
select * from website_pageviews;
select pageview_url, count(distinct website_pageview_id) as session_volume
from website_pageviews
where created_at < '2012-06-09'
group by pageview_url
order by session_volume desc;

-- => home, product, mr fuzzy get the bulk of traffic
-- Next steps:
-- > Dig into whether this list is also representative of our top entry pages
-- > Analyze the performance of each of our top pages to look for improvement opportunities

-- 2. Finding Top Entry Page: pull a list of top entry pages, pull all entry pages and rank them on entry volume
select * from website_pageviews;

create temporary table min_pageview_id
select website_session_id, min(website_pageview_id) as website_pageview_id
from website_pageviews
where created_at < '2012-06-12'
group by website_session_id;

select w.pageview_url, count(distinct w.website_session_id)
from  website_pageviews w left join min_pageview_id m 
on w.website_pageview_id = m.website_pageview_id
where created_at < '2012-06-12'
group by w.pageview_url
order by 2 desc;
-- => Traffic all comes in through the homepage => where should focus on making any improvements
-- Next steps:
-- > Analyze landing page performance, for the homepage specifically
-- > Think about  whether or not the homepage is the best initial experience for all customers

-- BUSINESS CONTEXT: we want to see landing page performance for a certain time period
-- Step 1: find the first website_pageview_id for relevant sessions
-- Step 2: identify the landing page of each session
-- Step 3: counting pageviews for each session, to identify "bounces'
-- Step 4: summarizing total sessions and bounced sessions, by LP

-- 3. Calculating Bounce Rates: all of our traffic is landing on homepage => check how it perfomrnace
-- See 3 numbers: sessions, bounce session, % of session with bounced (bounce rate)
create temporary table landing_page_session
select m.website_session_id, w.pageview_url as landing_page
from min_pageview_id m left join website_pageviews w
on w.website_pageview_id = m.website_pageview_id
where w.pageview_url = '/home';

create temporary table bounced_sessions
select 
	l.website_session_id, l.landing_page, 
    count(w.website_pageview_id) as count_of_pages_viewed
from landing_page_session l left join website_pageviews w
on l.website_session_id = w.website_session_id
group by
	l.website_session_id, l.landing_page
having count(w.website_pageview_id)=1;

select 
	count(distinct l.website_session_id) as sessions,
    count(distinct b.website_session_id) as bounced_sessions,
    count(distinct b.website_session_id)/count(distinct l.website_session_id) as bounce_rate
from landing_page_session l 
	left join bounced_sessions b
		on l.website_session_id = b.website_session_id;

-- 4. Analyzing landing page test: ran a new landing page (/lander-1), pull bounce rates for the two groups
select
	min(created_at) as first_created_at,
    min(website_pageview_id) as first_pageview_id
from website_pageviews
where pageview_url = '/lander-1'
and created_at is not null;
-- first_created_at = '2012-06-09 00:35:54'
-- first_pageview_id = 23504

create temporary table first_test_pageviews
select
	wp.website_session_id,
    min(wp.website_pageview_id) as min_pageview_id
from website_pageviews wp
	inner join website_sessions ws
		on ws.website_session_id = wp.website_session_id
        and ws.created_at < '2012-07-28'
        and wp.website_pageview_id > 23504
        and ws.utm_source = 'gsearch'
        and ws.utm_campaign = 'nonbrand'
group by
	wp.website_session_id;
    
create temporary table nonbrand_test_sessions_w_landing_page
select 
	ft.website_session_id, wp.pageview_url as landing_page
from first_test_pageviews ft
	left join website_pageviews wp
		on wp.website_pageview_id = ft.min_pageview_id
where wp.pageview_url in ('/home','/lander-1');

create temporary table nonbrand_test_bounced_sessions
select 
	nt.website_session_id, nt.landing_page, count(wp.website_pageview_id) as count_of_pages_viewed
from nonbrand_test_sessions_w_landing_page nt
left join website_pageviews wp
	on wp.website_session_id = nt.website_session_id
group by
	nt.website_session_id, nt.landing_page
having count(wp.website_pageview_id) = 1;

select 
	nl.landing_page, 
    count(distinct nl.website_session_id) as sessions, 
    count(distinct nb.website_session_id) as bounced_sessions,
    count(distinct nb.website_session_id)/count(distinct nl.website_session_id) as bounce_rates
from nonbrand_test_sessions_w_landing_page nl
	left join nonbrand_test_bounced_sessions nb
		on nl.website_session_id = nb.website_session_id
group by nl.landing_page;

-- 1. Finding Top Website Pages: most-viewed website pages, ranked by session volume
select * from website_pageviews;
select pageview_url, count(distinct website_session_id) as pageviews
from website_pageviews
where created_at < '2012-06-09'
group by pageview_url
order by pageviews desc ;
-- => Look at entry pages

-- 2. Finding the top entry pages
create temporary table first_pv_session
select website_session_id, min(website_pageview_id) as first_pv
from website_pageviews
where created_at < '2012-06-12'
group by 1;

select * from first_pv_session;
select wp.pageview_url, count(distinct fp.website_session_id)
from first_pv_session fp left join website_pageviews wp
on wp.website_pageview_id = fp.first_pv
where created_at < '2012-06-12'
group by wp.pageview_url
order by 2;
-- => Homepage (10714 session)

-- 3. Calculating Bounces Rate: 
-- bounced rate = số phiên chỉ xem một trang / tổng số phiên
create temporary table first_pageviews
select website_session_id, min(website_pageview_id) as first_pv
from website_pageviews
where created_at < '2012-06-14'
group by 1;

create temporary table session_home
select fp.website_session_id, wp.pageview_url
from first_pageviews fp left join website_pageviews wp
on fp.first_pv = wp.website_pageview_id
where wp.pageview_url = '/home';

create temporary table bounced_session
select 
	sh.website_session_id, sh.pageview_url, count(distinct wp.website_pageview_id)
from session_home sh left join website_pageviews wp
on sh.website_session_id = wp.website_session_id
group by 1,2
having count(distinct wp.website_pageview_id) = 1;

select
	sh.website_session_id, bs.website_session
	
	


    

