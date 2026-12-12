select * from posts;

insert into posts (author_id, category_id, title, body, created_at, views, published)
select 2,
	(select id from categories order by random() limit 1),
	'Нагрузочный пост №' || g,
	'Тестовое содержимое №' || g,
	now() - (g || ' minutes')::interval,
	(random() * 5000)::integer,
	(g % 5 <> 0)
from generate_series(1, 100000) as g;
 	
vacuum analyze posts;

SET enable_seqscan = on;

explain (analyze, buffers)
select id, title, views
from posts
where author_id = 3;

create index idx_authors_posts on posts(author_id);

explain (analyze, buffers)
select id, title, views
from posts
where category_id = 3 and published = true
order by views desc
limit 20;

create index idx_posts_cat_pub_views on posts (category_id, views desc) include (id, title) where published = true;

begin;
insert into categories (name)
values ('бурые медведи');
savepoint one_category;
insert into categories (name)
values ('новости');
rollback to savepoint one_category;
commit;

select * from categories;

BEGIN;
INSERT INTO categories (name)
VALUES ('слоны');
DO $$
BEGIN
    INSERT INTO categories (name)
    VALUES ('новости');
EXCEPTION
    WHEN unique_violation THEN
        RAISE NOTICE 'Категория уже существует';
END;
$$;
INSERT INTO categories (name)
VALUES ('спорт');
COMMIT;















