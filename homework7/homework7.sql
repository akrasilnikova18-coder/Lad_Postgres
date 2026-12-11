select * from posts;

alter table posts add column metadata jsonb;

update posts p
set metadata = '{"важность": "первая", "цвет": "зеленый"}'
where id = 1;

update posts p
set metadata = '{"язык": "русский", "баннер": "на главной"}'
where id = 5;

-- Задание 1
-- Процент роста/падения и скользящее среднее (LAG, AVG OVER с рамкой окна):
-- Изучите определение рамки окна ROWS BETWEEN 2 PRECEDING AND CURRENT ROW.
-- Для всех опубликованных постов в хронологическом порядке (ORDER BY created_at, id)
-- выведите: id, title, views, moving_avg_3 — скользящее среднее просмотров по текущему
-- и двум предыдущим постам, а также next_post_title — заголовок следующего по дате поста (LEAD(title)).

select
    id,
    title,
    views,
    created_at,
    round(
        avg(views) over (
            order by created_at, id
            rows between 2 preceding and current row
        ), 2
    ) as moving_avg_3,
    lead(title) over (
        order by created_at, id
    ) as next_post_title
from posts
where published = true
order by created_at, id;

-- Задание 2
-- FIRST_VALUE / LAST_VALUE и ловушка рамки по умолчанию:
-- Изучите поведение LAST_VALUE(...) OVER (PARTITION BY ... ORDER BY ...): почему по умолчанию
-- LAST_VALUE возвращает значение текущей строки, а не последней строки всего раздела
-- (из-за рамки RANGE BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)?
-- Напишите запрос, который выводит каждый пост рядом с названием самого первого
-- и самого последнего (по дате создания) поста своего автора, используя правильную рамку
-- ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING.

-- FIRST_VALUE возвращает значение первой строки рамки окна.
-- LAST_VALUE возвращает значение последней строки рамки окна.
-- По умолчанию при наличии ORDER BY используется рамка
-- RANGE BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW.
-- При уникальной сортировке LAST_VALUE возвращает
-- значение текущей строки, а не последней строки раздела.
-- Чтобы получить первый и последний посты каждого автора,
-- необходимо явно указать рамку всего раздела:
-- ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING.
-- PARTITION BY author_id разделяет посты по авторам,
-- а ORDER BY created_at, id задает хронологический порядок.

select p.id, a.username as author, p.title, p.created_at,
	first_value(p.title) over w as first_post_title,
	last_value(p.title) over w as last_post_title
from posts p 
left join authors a on a.id = p.author_id 
window w as (
	partition by a.username
	order by p.created_at, p.id 
	rows between unbounded preceding
	and unbounded following
)
order by p.created_at, p.id;

-- Задание 3
-- Топ-1 тег каждого автора через LATERAL:
-- Используя authors LEFT JOIN LATERAL (...) ON TRUE, найдите для каждого автора его главный
-- (самый часто используемый) тег в опубликованных постах (a.username, top_tag_name, uses_count), 
-- а при равенстве частоты — по алфавиту t.name ASC

select a.username, top_tag.top_tag_name, top_tag.uses_count
from authors a 
left join lateral (
	select t.name as top_tag_name, count(*) as uses_count
	from posts p
	join post_tags pt on pt.post_id = p.id 
	join tags t on t.id = pt.tag_id 
	where p.author_id = a.id and p.published = true
	group by t.id, t.name
	order by uses_count desc, t.name asc
	limit 1
) top_tag on true
order by a.username;

-- Задание 4
-- Поисковый рейтинг внутри категории (FTS + JSONB + оконная функция):
-- Объедините возможности Занятий 6 и 7: найдите все посты по поисковому запросу
-- websearch_to_tsquery('russian', ...) с фильтрацией по metadata (@>),
-- выведите их ts_rank_cd, место этого поста в поисковой выдаче (RANK() OVER (ORDER BY ts_rank_cd(...) DESC))
-- и сниппет ts_headline.

with search_results as (
	select id, title, category_id, body, 
		ts_rank_cd(
			to_tsvector('russian', title || ' ' || body),
			websearch_to_tsquery('russian', 'занимательная OR второй')
		) as search_rank
	from posts p 
	where to_tsvector('russian', title || ' ' || body) @@ websearch_to_tsquery('russian', 'занимательная OR второй')
	and metadata @> '{"язык": "русский"}' :: jsonb
) 
select id, title, category_id, search_rank,
	rank() over (
		partition by category_id
		order by search_rank desc
	) as search_position,
	ts_headline(
		'russian', title || ' ' || body, websearch_to_tsquery('russian', 'занимательная OR второй')
		) as snippet
from search_results
order by category_id, search_position, id;
	
-- Задание 5
-- **ИИ-практика: декомпозиция и ревью сложного SQL (* со звёздочкой):**
-- Попросите любого ИИ-ассистента написать запрос на нашей схеме blog: «Выведи авторов,
-- чей суммарный рейтинг/просмотры за последний месяц вошли в топ-50% (медиана или NTILE(2)),
-- вместе с их лучшим постом и числом уникальных комментаторов под их постами».
-- Вставьте в homework7.sql: -- ваш точный промпт (в комментарии);
-- исходный запрос, который выдал ИИ;
-- ваш разбор: какие ошибки или неточности (если были — имена колонок, NULL, LEFT JOIN,
-- умножение строк, устаревшие приёмы) вы нашли и исправленную проверенную версию запроса,
-- которая реально работает на вашей БД blog.

-- Нейронка Deepseek

-- Промпт: "Есть база данных с таблицами: авторы (поля: id, username),
-- посты (поля: id, author_id, views, title, body, created_at),
-- комментарии (поля: id, author_id, title, body, created_at),
-- таблица посты-комментарии (поля: post_id, comment_id).
-- Выведи авторов, чей суммарный рейтинг/просмотры за последний месяц вошли в топ-50% (медиана или NTILE(2)), 
-- вместе с их лучшим постом и числом уникальных комментаторов под их постами

-- Ответ нейронки
WITH month_posts AS (
    -- посты за последний месяц
    SELECT p.id,
           p.author_id,
           p.title,
           p.views,
           p.created_at
    FROM posts p
    WHERE p.created_at >= NOW() - INTERVAL '1 month'
),
author_views AS (
    -- суммарные просмотры автора за месяц
    SELECT author_id,
           SUM(views) AS total_views
    FROM month_posts
    GROUP BY author_id
),
ranked_authors AS (
    -- делим на 2 корзины, корзина 1 = топ-50%
    SELECT author_id,
           total_views,
           NTILE(2) OVER (ORDER BY total_views DESC) AS bucket
    FROM author_views
),
top_authors AS (
    SELECT author_id, total_views
    FROM ranked_authors
    WHERE bucket = 1
),
best_post AS (
    -- лучший пост каждого автора (по просмотрам за месяц)
    SELECT author_id, id AS post_id, title, views,
           ROW_NUMBER() OVER (PARTITION BY author_id ORDER BY views DESC, id) AS rn
    FROM month_posts
),
unique_commenters AS (
    -- число уникальных комментаторов под постами автора
    SELECT p.author_id,
           COUNT(DISTINCT c.author_id) AS unique_commenters
    FROM posts p
    JOIN posts_comments pc ON pc.posts_id = p.id      -- таблица "посты-комментарии"
    JOIN comments c       ON c.id = pc.comment_id
    GROUP BY p.author_id
)
SELECT a.id           AS author_id,
       a.username,
       ta.total_views,
       bp.post_id     AS best_post_id,
       bp.title       AS best_post_title,
       bp.views       AS best_post_views,
       COALESCE(uc.unique_commenters, 0) AS unique_commenters
FROM top_authors ta
JOIN authors a          ON a.id = ta.author_id
JOIN best_post bp       ON bp.author_id = ta.author_id AND bp.rn = 1
LEFT JOIN unique_commenters uc ON uc.author_id = ta.author_id
ORDER BY ta.total_views DESC;

-- Исправила в таблице "posts-comments" в названии таблицы и свойства "post" на "posts"

-- Была неточность в дате и отсутствовала верхняя граница периода

-- Суммарные просмотры за месяц — логическая неточность
-- Фактически запрос подсчитывает накопленные просмотры постов, созданных за последний месяц, 
-- а не все просмотры, полученные автором за месяц.

-- NTILE(2) может некорректно разделять авторов.
-- У авторов может быть одинаковое количество просмотров, но в рейтинг попадет только один из них.
-- Лучше применить DISTINCT ON

-- Просмотры подсчитываются по постам за последний месяц, а комментаторы — по всем постам автора за всё время.
-- Если необходимо дополнительно учитывать только комментарии, оставленные в течение последнего месяца, следует добавить:
-- WHERE c.created_at >= NOW() - INTERVAL '1 month' AND c.created_at <= NOW()

-- Если колонка views допускает пустые значения, возникает ещё одна проблема.
-- В PostgreSQL при сортировке DESC значения NULL по умолчанию располагаются первыми.
-- Решение: COALESCE(p.views, 0) AS views

-- Исходный вариант: ORDER BY ta.total_views DESC;
-- При одинаковом количестве просмотров порядок авторов не гарантирован.
-- Лучше: ORDER BY ta.total_views DESC, a.id;


-- В итоге получилось так:
WITH month_posts AS (
    SELECT
        p.id,
        p.author_id,
        p.title,
        COALESCE(p.views, 0) AS views
    FROM posts p
    WHERE p.created_at >= NOW() - INTERVAL '1 month'
      AND p.created_at <= NOW()
      AND p.author_id IS NOT NULL
),
author_views AS (
    SELECT
        author_id,
        SUM(views) AS total_views
    FROM month_posts
    GROUP BY author_id
),
ranked_authors AS (
    SELECT
        author_id,
        total_views,
        RANK() OVER (
            ORDER BY total_views DESC
        ) AS author_rank,
        COUNT(*) OVER () AS authors_count
    FROM author_views
),
top_authors AS (
    SELECT
        author_id,
        total_views
    FROM ranked_authors
    WHERE author_rank <= CEIL(authors_count / 2.0)
),
best_post AS (
    SELECT DISTINCT ON (mp.author_id)
        mp.author_id,
        mp.id AS post_id,
        mp.title,
        mp.views
    FROM month_posts mp
    ORDER BY mp.author_id, mp.views DESC, mp.id
),
commenter_stats AS (
    SELECT
        mp.author_id,
        COUNT(DISTINCT c.author_id) AS commenters_count
    FROM month_posts mp
    JOIN posts_comments pc
        ON pc.posts_id = mp.id
    JOIN comments c
        ON c.id = pc.comment_id
    WHERE c.created_at >= NOW() - INTERVAL '1 month'
      AND c.created_at <= NOW()
    GROUP BY mp.author_id
)
SELECT
    a.id AS author_id,
    a.username AS username,
    ta.total_views,
    bp.post_id AS best_post_id,
    bp.title AS best_post_title,
    bp.views AS best_post_views,
    COALESCE(cs.commenters_count, 0) AS unique_commenters
FROM top_authors ta
JOIN authors a
    ON a.id = ta.author_id
JOIN best_post bp
    ON bp.author_id = ta.author_id
LEFT JOIN commenter_stats cs
    ON cs.author_id = ta.author_id
ORDER BY
    ta.total_views DESC,
    a.id;


