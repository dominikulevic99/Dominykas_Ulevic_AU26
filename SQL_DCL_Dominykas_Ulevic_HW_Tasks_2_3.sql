-- 1 task 
/*
 
 -- Current connection
 SELECT current_database(), current_user, session_user;
 
 -- Database settings
 SELECT
 datname,
 pg_get_userbyid(datdba) AS owner,
 datallowconn,
 datconnlimit
 FROM pg_database
 WHERE datname = current_database();
 
 -- Roles
 SELECT
 rolname,
 rolsuper,
 rolcanlogin,
 rolcreaterole,
 rolcreatedb,
 rolconnlimit
 FROM pg_roles
 ORDER BY rolname;
 
 -- Role memberships
 SELECT
 member.rolname AS member_role,
 parent.rolname AS granted_role
 FROM pg_auth_members AS m
 JOIN pg_roles AS member ON member.oid = m.member
 JOIN pg_roles AS parent ON parent.oid = m.roleid;
 
 -- Table privileges
 SELECT
 grantee,
 table_schema,
 table_name,
 privilege_type
 FROM information_schema.role_table_grants
 WHERE table_schema = 'public'
 ORDER BY grantee, table_name;
 
 -- RLS policies
 SELECT *
 FROM pg_policies
 WHERE schemaname = 'public';
 
 -- Authentication settings
 SHOW hba_file;
 SHOW password_encryption;
 SHOW ssl;
 
 */
-- 2 task
-- Creating new user with onlu connecting ability
CREATE ROLE rentaluser LOGIN PASSWORD 'rentalpassword' NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT;
GRANT CONNECT ON DATABASE dvdrental TO rentaluser;
-- Ensure the role has no table permissions initially
REVOKE ALL ON ALL TABLES IN SCHEMA public
FROM rentaluser;
-- Giving for new user reading permission for customer table 
GRANT USAGE ON SCHEMA public TO rentaluser;
GRANT SELECT ON public.customer TO rentaluser;
-- creating new group
CREATE ROLE rental NOLOGIN;
-- adding new user to the group
GRANT rental TO rentaluser;
-- granting access to the group rental
GRANT INSERT,
    UPDATE ON TABLE public.rental TO rental;
GRANT USAGE,
    SELECT ON SEQUENCE public.rental_rental_id_seq TO rental;
GRANT USAGE ON SCHEMA public TO rental;
-- no we need to swich connection to the rental user and test if this works
SELECT current_user;
-- 2 task
-- Creating new user with onlu connecting ability
CREATE ROLE rentaluser LOGIN PASSWORD 'rentalpassword' NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT;
GRANT CONNECT ON DATABASE dvdrental TO rentaluser;
-- Ensure the role has no table permissions initially
REVOKE ALL ON ALL TABLES IN SCHEMA public
FROM rentaluser;
-- Giving for new user reading permission for customer table 
GRANT USAGE ON SCHEMA public TO rentaluser;
GRANT SELECT ON public.customer TO rentaluser;
-- creating new group
CREATE ROLE rental NOLOGIN;
-- adding new user to the group
GRANT rental TO rentaluser;
-- granting access to the group rental
ALTER ROLE rentaluser INHERIT;
GRANT INSERT,
    UPDATE ON TABLE public.rental TO rental;
GRANT USAGE,
    SELECT ON SEQUENCE public.rental_rental_id_seq TO rental;
-- no we need to swich connection to the rental user and test if this works
SELECT current_user;
-- insert to public.rental
INSERT INTO public.rental (rental_date, inventory_id, customer_id, staff_id)
VALUES (
        CURRENT_TIMESTAMP,
        1,
        1,
        1
    );
-- revoke permission
REVOKE
INSERT ON public.rental
FROM rental;
-- inspecting customer 
SELECT c.customer_id,
    c.first_name,
    c.last_name,
    COUNT(DISTINCT r.rental_id) AS rental_count,
    COUNT(DISTINCT p.payment_id) AS payment_count
FROM public.customer AS c
    JOIN public.rental AS r ON r.customer_id = c.customer_id
    JOIN public.payment AS p ON p.customer_id = c.customer_id
GROUP BY c.customer_id,
    c.first_name,
    c.last_name
HAVING COUNT(DISTINCT r.rental_id) > 0
    AND COUNT(DISTINCT p.payment_id) > 0
LIMIT 1;
-- creating the role
CREATE ROLE client_dominykas_ulevic LOGIN PASSWORD 'client-password' NOSUPERUSER NOCREATEDB NOCREATEROLE INHERIT;
-- granting permmision
GRANT CONNECT ON DATABASE dvdrental TO client_dominykas_ulevic;
GRANT USAGE ON SCHEMA public TO client_dominykas_ulevic;
-- check connection
SELECT current_user;
-- denied access
SELECT *
FROM public.customer;
GRANT SELECT ON public.customer TO client_dominykas_ulevic;
-- successsful
SELECT *
FROM public.customer
WHERE customer_id = 1;
--taks 3
GRANT USAGE ON SCHEMA public TO client_dominykas_ulevic;
GRANT SELECT ON public.rental,
    public.payment TO client_dominykas_ulevic;
-- altering secutiry level to users tables
ALTER TABLE public.rental ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payment ENABLE ROW LEVEL SECURITY;
-- defyining policies
CREATE POLICY client_dominykas_ulevic_rental_policy ON public.rental FOR
SELECT TO client_dominykas_ulevic USING (customer_id = 1);
CREATE POLICY client_dominykas_ulevic_payment_policy ON public.payment FOR
SELECT TO client_dominykas_ulevic USING (customer_id = 1);
-- testing with user client_dominykas_ulevic
SELECT current_user;
SELECT *
FROM public.rental;
SELECT *
FROM public.payment;
-- test acces to other tables
SELECT *
FROM public.rental
WHERE customer_id <> 1;
-- result as expected no data