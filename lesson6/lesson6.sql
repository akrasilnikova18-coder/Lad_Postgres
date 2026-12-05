select * from posts;

select id, title
from posts p 
where title ilike '%физики%';

select id, title, to_tsvector('russian', title) as vector
from posts p 
where to_tsvector('russian', title) @@ plainto_tsquery('russian', 'физики');

select to_tsvector('russian', 'Моя первая самая длинная строка на русском') @@ to_tsquery('russian', 'строки & самый') as search;

select id, title, content, to_tsvector('russian', title ||' '|| content) as vector,
to_tsquery('russian', 'мой <-> второй') as qwery
from posts p 
where to_tsvector('russian', title ||' '|| content) @@ to_tsquery('russian', 'мой <-> пост');

insert into posts (title, content, author_id, category_id, views, rating) values 
('География', 'Моя новая первая статья', 1, 3, 56, 3);

select id, title, content, to_tsvector('russian', title ||' '|| content) as vector,
plainto_tsquery('russian', 'мой история') as qwery
from posts p 
where to_tsvector('russian', title ||' '|| content) @@ plainto_tsquery('russian', 'мой история');

select id, title, content, ts_rank(to_tsvector('russian', title ||' '|| content), to_tsquery('russian', 'второй | химия')) as rank
from posts p 
where to_tsvector('russian', title ||' '|| content) @@ to_tsquery('russian', 'второй | химия')
order by rank desc;

insert into posts (title, content, author_id, category_id, views, rating) values 
('Неорганическая химия', 'Мой второй пост про химию', 1, 3, 56, 3);

select id, title, content, ts_rank_cd(to_tsvector('russian', content), to_tsquery('russian', 'второй | химия')) as rank
from posts p 
where to_tsvector('russian', content) @@ to_tsquery('russian', 'второй | химия')
order by rank desc;

insert into posts (title, content, author_id, category_id, views, rating) values 
('Органическая химия', 'Химия вторая', 2, 3, 156, 4);

select id, title, content, 
ts_headline('russian', title ||' '|| content, to_tsquery('russian', 'второй | химия'), 'StartSel=<mark>, StopSel=</mark>')
from posts p 
where to_tsvector('russian', title ||' '|| content) @@ to_tsquery('russian', 'второй | химия');

alter table posts add column metadata jsonb;

update posts p
set metadata = '{"важность": "первая", "цвет": "зеленый"}'
where id = 1;

select metadata -> 'важность' as priority_json, metadata ->> 'важность' as priority_text
from posts
where id = 1;


















