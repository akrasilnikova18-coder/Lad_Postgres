SELECT pg_backend_pid();

begin;

select *
from public.email_jobs_new
where status = 'pending'
order  BY id
limit 1
for update skip locked;

commit;

begin;

select *
from public.email_jobs_new
where status = 'pending'
order  BY id
limit 1
for update nowait;