-- CLEAN UP (run first) - Skip service_class since it's already inserted
DELETE FROM promo.campaign_allowed_services;
DELETE FROM promo.promo_codes;
DELETE FROM promo.promotion_campaigns;
DELETE FROM promo.discount_rules;
DELETE FROM promo.user_segment_memberships;
DELETE FROM promo.user_segments;
DELETE FROM promo.users;
-- DELETE FROM promo.service_class; -- SKIPPED - already exists

-- Verify existing service classes
SELECT id, service_type, service_option, schedule_type, trip_type, booking_type, service_category FROM promo.service_class;

-- 01 - Users
INSERT INTO promo.users (user_id, phone, lifetime_trips, is_corporate, created_at) VALUES 
('test_user_1', '+8801700000001', 5, false, NOW()),
('test_user_2', '+8801700000002', 50, false, NOW()),
('test_user_blacklisted', '+8801700000003', 10, false, NOW());

-- Verify
SELECT * FROM promo.users;
INSERT INTO promo.users (user_id, phone, lifetime_trips, is_corporate, created_at) VALUES 
('test_user_1', '+8801700000001', 5, false, NOW()),
('test_user_2', '+8801700000002', 50, false, NOW()),
('test_user_blacklisted', '+8801700000003', 10, false, NOW());

-- Verify
SELECT * FROM promo.users;

-- 03 - User Segments
INSERT INTO promo.user_segments (name, description, segment_type, criteria, is_active, created_at) VALUES 
('All Users', 'General segment for all users', 'STATIC', '{}', true, NOW()),
('VIP Users', 'Users with 25+ trips', 'DYNAMIC', '{"minTrips": 25}', true, NOW()),
('New Users', 'Users with less than 10 trips', 'DYNAMIC', '{"maxTrips": 10}', true, NOW());

-- Verify
SELECT id, name, segment_type FROM promo.user_segments;

-- 04 - User Segment Memberships
-- test_user_1 -> All Users, New Users
INSERT INTO promo.user_segment_memberships (user_id, segment_id, joined_at, last_evaluated_at, source, created_at)
SELECT 'test_user_1', us.id, NOW(), NOW(), 'AUTOMATIC', NOW()
FROM promo.user_segments us WHERE us.name = 'All Users';

INSERT INTO promo.user_segment_memberships (user_id, segment_id, joined_at, last_evaluated_at, source, created_at)
SELECT 'test_user_1', us.id, NOW(), NOW(), 'AUTOMATIC', NOW()
FROM promo.user_segments us WHERE us.name = 'New Users';

-- test_user_2 -> All Users, VIP Users
INSERT INTO promo.user_segment_memberships (user_id, segment_id, joined_at, last_evaluated_at, source, created_at)
SELECT 'test_user_2', us.id, NOW(), NOW(), 'AUTOMATIC', NOW()
FROM promo.user_segments us WHERE us.name = 'All Users';

INSERT INTO promo.user_segment_memberships (user_id, segment_id, joined_at, last_evaluated_at, source, created_at)
SELECT 'test_user_2', us.id, NOW(), NOW(), 'AUTOMATIC', NOW()
FROM promo.user_segments us WHERE us.name = 'VIP Users';

-- Verify
SELECT usm.user_id, us.name as segment_name 
FROM promo.user_segment_memberships usm
JOIN promo.user_segments us ON usm.segment_id = us.id
ORDER BY usm.user_id;

-- 05 - User Blacklist (test data)
INSERT INTO promo.user_blacklist (user_id, blacklist_type, reason, is_active, created_at) VALUES 
('test_user_blacklisted', 'GLOBAL', 'Test blacklist user', true, NOW());

-- Verify
SELECT user_id, blacklist_type, reason FROM promo.user_blacklist;

-- 06 - Discount Rules
INSERT INTO promo.discount_rules (name, discount_type, discount_value, max_discount_cap, min_fare_threshold, requires_promo, is_active, created_at) VALUES 
('20% Off Max 100', 'PERCENTAGE', 20.00, 100.00, 50.00, true, true, NOW()),
('Flat 50 BDT', 'FLAT', 50.00, NULL, 80.00, false, true, NOW()),
('Free Ride 200', 'FREE_RIDE', 200.00, NULL, 0.00, true, true, NOW());

-- Verify
SELECT id, name, discount_type, discount_value FROM promo.discount_rules;

-- 07 - Promotion Campaigns
-- Campaign 1: Promo Code Campaign (targets All Users segment)
INSERT INTO promo.promotion_campaigns (
    code, name, description, promo_type, priority, status, 
    start_date, end_date, timezone, discount_rule_id,
    max_uses_per_user, max_uses_per_day, max_total_uses, current_total_uses,
    budget_limit, current_spend, cost_per_acquisition_target,
    min_user_age_days, max_user_lifetime_trips,
    target_segments, target_cities, target_vehicle_types, 
    target_pick_up_zones, target_drop_off_zones,
    allowed_payment_methods, excluded_payment_methods,
    stackable_with_campaigns, mutually_exclusive_campaigns,
    approved_by, approved_at, created_at
)
SELECT 
    'SAVE20', 'Save 20% Campaign', '20% discount with promo code', 'PROMO_CODE', 1, 'ACTIVE',
    NOW() - INTERVAL '1 day', NOW() + INTERVAL '30 days', 'UTC', dr.id,
    5, NULL, 1000, 0,
    50000.00, 0.00, NULL,
    NULL, NULL,
    ARRAY[1]::bigint[], ARRAY['dhaka']::varchar[], ARRAY['CAR', 'BIKE']::varchar[],
    NULL, NULL,
    NULL, NULL,
    NULL, NULL,
    NULL, NULL, NOW()
FROM promo.discount_rules dr WHERE dr.name = '20% Off Max 100';

-- Campaign 2: Backend Campaign (targets VIP Users)
INSERT INTO promo.promotion_campaigns (
    code, name, description, promo_type, priority, status, 
    start_date, end_date, timezone, discount_rule_id,
    max_uses_per_user, max_uses_per_day, max_total_uses, current_total_uses,
    budget_limit, current_spend, cost_per_acquisition_target,
    min_user_age_days, max_user_lifetime_trips,
    target_segments, target_cities, target_vehicle_types, 
    target_pick_up_zones, target_drop_off_zones,
    allowed_payment_methods, excluded_payment_methods,
    stackable_with_campaigns, mutually_exclusive_campaigns,
    approved_by, approved_at, created_at
)
SELECT 
    NULL, 'VIP Auto Discount', 'Automatic discount for VIP users', 'BACKEND', 2, 'ACTIVE',
    NOW() - INTERVAL '1 day', NOW() + INTERVAL '30 days', 'UTC', dr.id,
    10, NULL, NULL, 0,
    NULL, 0.00, NULL,
    NULL, NULL,
    ARRAY[2]::bigint[], NULL, ARRAY['CAR']::varchar[],
    NULL, NULL,
    NULL, NULL,
    NULL, NULL,
    NULL, NULL, NOW()
FROM promo.discount_rules dr WHERE dr.name = 'Flat 50 BDT';

-- Campaign 3: Free Ride for New Users
INSERT INTO promo.promotion_campaigns (
    code, name, description, promo_type, priority, status, 
    start_date, end_date, timezone, discount_rule_id,
    max_uses_per_user, max_uses_per_day, max_total_uses, current_total_uses,
    budget_limit, current_spend, cost_per_acquisition_target,
    min_user_age_days, max_user_lifetime_trips,
    target_segments, target_cities, target_vehicle_types, 
    target_pick_up_zones, target_drop_off_zones,
    allowed_payment_methods, excluded_payment_methods,
    stackable_with_campaigns, mutually_exclusive_campaigns,
    approved_by, approved_at, created_at
)
SELECT 
    'WELCOME', 'Welcome Free Ride', 'Free ride for new users', 'PROMO_CODE', 1, 'ACTIVE',
    NOW() - INTERVAL '1 day', NOW() + INTERVAL '30 days', 'UTC', dr.id,
    1, NULL, 500, 0,
    100000.00, 0.00, NULL,
    NULL, NULL,
    ARRAY[3]::bigint[], ARRAY['dhaka', 'chittagong']::varchar[], NULL,
    NULL, NULL,
    NULL, NULL,
    NULL, NULL,
    NULL, NULL, NOW()
FROM promo.discount_rules dr WHERE dr.name = 'Free Ride 200';

-- Verify
SELECT id, code, name, promo_type, status, target_segments, target_cities FROM promo.promotion_campaigns;

-- 08 - Campaign Allowed Services
-- SAVE20 campaign -> CAR ECONOMY, BIKE ECONOMY
INSERT INTO promo.campaign_allowed_services (campaign_id, service_class_id)
SELECT pc.id, sc.id
FROM promo.promotion_campaigns pc, promo.service_class sc
WHERE pc.code = 'SAVE20' AND sc.service_type = 'CAR' AND sc.service_option = 'ECONOMY';

INSERT INTO promo.campaign_allowed_services (campaign_id, service_class_id)
SELECT pc.id, sc.id
FROM promo.promotion_campaigns pc, promo.service_class sc
WHERE pc.code = 'SAVE20' AND sc.service_type = 'BIKE' AND sc.service_option = 'ECONOMY';

-- VIP Auto Discount -> CAR ECONOMY, CAR PRIME
INSERT INTO promo.campaign_allowed_services (campaign_id, service_class_id)
SELECT pc.id, sc.id
FROM promo.promotion_campaigns pc, promo.service_class sc
WHERE pc.name = 'VIP Auto Discount' AND sc.service_type = 'CAR' AND sc.service_option = 'ECONOMY';

INSERT INTO promo.campaign_allowed_services (campaign_id, service_class_id)
SELECT pc.id, sc.id
FROM promo.promotion_campaigns pc, promo.service_class sc
WHERE pc.name = 'VIP Auto Discount' AND sc.service_type = 'CAR' AND sc.service_option = 'PRIME';

-- WELCOME campaign -> All service classes
INSERT INTO promo.campaign_allowed_services (campaign_id, service_class_id)
SELECT pc.id, sc.id
FROM promo.promotion_campaigns pc, promo.service_class sc
WHERE pc.code = 'WELCOME';

-- Verify
SELECT pc.code, pc.name, sc.service_type, sc.service_option
FROM promo.campaign_allowed_services cas
JOIN promo.promotion_campaigns pc ON cas.campaign_id = pc.id
JOIN promo.service_class sc ON cas.service_class_id = sc.id
ORDER BY pc.code, sc.service_type, sc.service_option;

-- 09 - Promo Codes
-- SAVE20 promo code
INSERT INTO promo.promo_codes (
    code, campaign_id, is_active, is_single_use, is_user_specific, 
    user_specific_id, code_type, max_use, current_uses,
    first_used_at, last_used_at, created_at
)
SELECT 
    'SAVE20', pc.id, true, false, false, 
    NULL, 'MANUAL', 1000, 0,
    NULL, NULL, NOW()
FROM promo.promotion_campaigns pc WHERE pc.code = 'SAVE20';

-- WELCOME promo code
INSERT INTO promo.promo_codes (
    code, campaign_id, is_active, is_single_use, is_user_specific, 
    user_specific_id, code_type, max_use, current_uses,
    first_used_at, last_used_at, created_at
)
SELECT 
    'WELCOME', pc.id, true, true, false, 
    NULL, 'MANUAL', 500, 0,
    NULL, NULL, NOW()
FROM promo.promotion_campaigns pc WHERE pc.code = 'WELCOME';

-- Verify
SELECT pc.code as campaign_code, prc.code as promo_code, prc.max_use, prc.is_single_use
FROM promo.promo_codes prc
JOIN promo.promotion_campaigns pc ON prc.campaign_id = pc.id;

-- 10 - Final verification query (what our API should return)
SELECT 
    pc.id as campaign_id,
    pc.name as campaign_name,
    pc.promo_type,
    pc.end_date as expiry_date,
    dr.name as discount_rule_name,
    dr.discount_type,
    dr.discount_value,
    dr.max_discount_cap,
    dr.min_fare_threshold,
    dr.requires_promo,
    sc.id as service_class_id,
    sc.service_type,
    sc.service_option,
    sc.schedule_type,
    sc.trip_type,
    sc.booking_type,
    sc.service_category,
    prc.code as promo_code
FROM promo.promotion_campaigns pc
JOIN promo.discount_rules dr ON pc.discount_rule_id = dr.id
JOIN promo.campaign_allowed_services cas ON pc.id = cas.campaign_id
JOIN promo.service_class sc ON cas.service_class_id = sc.id
LEFT JOIN promo.promo_codes prc ON pc.id = prc.campaign_id AND prc.is_active = true
WHERE pc.status = 'ACTIVE'
ORDER BY pc.priority, sc.id;
