-- Задание 1
-- Полнотекстовый поиск по постам. Добавьте в таблицу posts ещё 5 постов (не забудьте про формы слова — например, «пост»,
-- «поста», «постов»). Напишите запрос, который находит все посты по слову в любой форме через
-- to_tsvector + plainto_tsquery (конфиг 'russian'). Затем выполните тот же поиск через ILIKE
-- и запишите в комментарии, чем отличаются результаты и почему.

select * from posts;
select * from categories;
select * from authors;

insert into authors (name, email) values 
('Nadezhda', '67890'),
('Alina', '456123');

insert into posts (title, content, author_id, category_id, views, rating) values 
('Геология', 'Много новых постов', 3, 1, 45, 4),
('Астрономия', 'Комментарий к первому посту', 2, 3, 127, 4),
('Литература', 'Ссылка для третьего поста', 1, 4, 64, 4),
('Философия', 'Мой пятый пост', 4, 4, 23, 4),
('Информатика', 'Комментарий к третьему посту', 4, 3, 345, 4);

select id, title, content from posts p 
where to_tsvector('russian', title || ' ' || content) @@ plainto_tsquery('russian', 'посты')
order by id;

select id, title, content from posts p 
where content ilike '%постов%' or title ilike '%постов%'
order by id;

-- to_tsvector + plainto_tsquery ищет посты в любой словоформе, найдено 12 строк, 
-- ilike ищет точное совпадение по 'постов', найдена 1 строка

-- Задание 2
-- Ранжирование и сниппеты. Для найденных постов отсортируйте выдачу по релевантности (ts_rank),
-- выведите топ-3, а для каждого — сниппет через ts_headline с подсветкой <mark>. Сравните ts_rank и ts_rank_cd.

select id, title, content,
ts_rank (to_tsvector('russian', title || ' ' || content), plainto_tsquery('russian', 'химия')) as rank,
ts_headline('russian', title ||' '|| content, plainto_tsquery('russian', 'химия'), 'StartSel=<mark>, StopSel=</mark>') as snippet
from posts p 
where to_tsvector('russian', title || ' ' || content) @@ plainto_tsquery('russian', 'химия')
order by rank desc 
limit 3;

select id, title, content,
ts_rank_cd (to_tsvector('russian', title || ' ' || content), plainto_tsquery('russian', 'химия')) as rank,
ts_headline('russian', title ||' '|| content, plainto_tsquery('russian', 'химия'), 'StartSel=<mark>, StopSel=</mark>') as snippet
from posts p 
where to_tsvector('russian', title || ' ' || content) @@ plainto_tsquery('russian', 'химия')
order by rank desc 
limit 3;

-- ts_rank рассчитывает релевантность на основе частоты встречаемости и весов поисковых лексем.
-- ts_rank_cd дополнительно учитывает близость искомых слов друг к другу.

-- Задание 3
-- Индекс и EXPLAIN. Добавьте сгенерированную tsvector-колонку и создайте GIN-индекс. Затем:
-- вставьте не менее 1000 постов через generate_series;
-- выполните EXPLAIN (ANALYZE) для поискового запроса до и после создания индекса;
-- опишите в комментарии разницу в плане (Seq Scan → Bitmap Index Scan) и во времени.

-- Вставляем 1000 постов
insert into posts (title, content, author_id, category_id, views, rating)
select 'Тестовая статья № ' || i,
	case 
		when i % 100 = 0
			then 'Сегодня мы учимся создавать посты'
		else 'Изучаем программирование и базы данных'
	end,
    (floor(random() * 4) + 1)::integer,
    (array[1, 3, 4])[floor(random() * 3)::integer + 1],
    floor(random() * 1000)::integer,
    floor(random() * 6)::integer
from generate_series(1, 1000) as i;

-- Выполняем поиск до создания индекса
explain select id, title, content
from posts
where to_tsvector('russian', title || ' ' || content) @@ plainto_tsquery('russian', 'посты');
-- cost=0.00..292.25

-- Создаем индекс
alter table posts 
add column search_vector tsvector
generated always as (
	to_tsvector('russian', title || ' ' || content)
) stored;

create index posts_search_idx on posts using gin (search_vector);

-- Второй раз запрашиваем после создания индекса
explain select id, title, content
from posts
where search_vector @@ plainto_tsquery('russian', 'посты');
-- cost=8.58..24.45

-- Без индекса стоимость 24.45, с индексом 8.58
-- Начальная стоимость индексного поиска может быть выше из-за предварительного обращения к индексу

-- Задание 4 
-- websearch_to_tsquery и русский язык. Изучите websearch_to_tsquery('russian', ...): кавычки для точной фразы
-- ("точная фраза"), -слово для исключения, OR и * для префикса. Напишите запрос, который ищет по фразе
-- с исключением слова, и проверьте результат. Затем установите русский конфиг по умолчанию для базы
-- (ALTER DATABASE … SET default_text_search_config = 'russian';) и запишите в комментарии, зачем это нужно
-- (чтобы не указывать конфиг в каждом вызове и чтобы конфигурация поиска совпадала с индексом).

-- Поиск с исключением
select id, title, content
from posts 
where search_vector @@
    websearch_to_tsquery(
        'russian',
        '"создавать посты" -комментарий'
    )
order by id;

-- Поиск с условием OR
select id, title, content
from posts
where search_vector @@
    websearch_to_tsquery(
        'russian',
        'геология OR программирование'
    );

-- Установка русского конфига для базы по умолчанию
select current_database();
show default_text_search_config;

alter database myblog
set default_text_search_config = 'russian';

select id, title, content
from posts 
where search_vector @@
    websearch_to_tsquery('"создавать посты" -комментарий')
order by id;

-- Нужно, чтобы не указывать конфиг в каждом вызове и чтобы конфигурация поиска совпадала с индексом

-- Задание 5
-- JSONB + индекс. Добавьте в posts колонку meta JSONB, заполните её данными
-- (автор, теги, просмотры, произвольные поля) и напишите запросы с операторами ->, ->>, @>.
-- Создайте GIN-индекс по meta, выполните EXPLAIN для запроса с @> до и после индекса и опишите разницу.

-- Колонка metadata уже есть, код не применяю

alter table posts add column metadata jsonb;

-- Заполняем данные
update posts p
set metadata = '{"автор": "Анна", "приоритет": "максимальный", "на главную": "да"}'
where id = 25;

update posts p
set metadata = '{"автор": "Ирина", "приоритет": "нормальный", "на главную": "да"}'
where id = 24;

update posts p
set metadata = '{"автор": "Роман", "приоритет": "максимальный", "на главную": "нет"}'
where id = 26;

select metadata -> 'приоритет' as author_json, metadata ->> 'приоритет' as author_text
from posts
where id = 26;

explain select id, title, content
from posts p 
where metadata @> '{"приоритет": "максимальный"}'::jsonb;
-- cost=0.00..76.67 до создания индекса
-- cost=12.92..16.93 после создания индекса
-- почти 13 секунд тратит на предварительное обращение к индексу, но сам запрос занимает меньше времени,
-- поэтому, если записей много, то экономит время

create index posts_metadata_idx on posts using gin (metadata);
