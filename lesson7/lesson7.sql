select * from authors a;
select * from comments c;
select * from posts;
select * from categories c;

CREATE TABLE comments (
    id SERIAL PRIMARY KEY,
    author_id INTEGER NOT NULL REFERENCES authors(id),
    title VARCHAR(255) NOT NULL,
    body TEXT NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE posts_comments (
    posts_id INTEGER NOT NULL REFERENCES posts(id) ON DELETE CASCADE,
    comment_id INTEGER NOT NULL REFERENCES comments(id) ON DELETE CASCADE,
    PRIMARY KEY (posts_id, comment_id)
);

INSERT INTO comments (author_id, title, body, created_at)
VALUES
    (1, 'Отличная статья', 'Спасибо за полезную информацию!', '2026-12-01 10:30:00'),
    (2, 'Есть вопрос', 'Можно подробнее объяснить этот пример?', '2026-12-01 12:15:00'),
    (3, 'Полезный материал', 'Применил полученные знания на практике.', '2026-12-02 09:00:00'),
    (1, 'Дополнение', 'Предлагаю рассмотреть еще один вариант.', '2026-12-02 15:45:00'),
    (5, 'Интересный подход', 'Раньше не использовал такой способ.', '2026-12-03 11:20:00'),
    (2, 'Нашел ошибку', 'В примере необходимо исправить условие.', '2026-12-04 14:10:00'),
    (3, 'Благодарность', 'Очень понятное объяснение.', '2026-12-05 16:30:00'),
    (6, 'Рекомендация', 'Можно добавить больше практических примеров.', '2026-12-06 10:00:00'),
    (1, 'Согласен', 'Полностью согласен с автором статьи.', '2026-12-07 13:15:00'),
    (2, 'Новый вопрос', 'Как это работает с большими объемами данных?', '2026-12-09 18:00:00')
RETURNING id, author_id, title;

INSERT INTO posts_comments (posts_id, comment_id)
VALUES
    (1, 11),
    (1, 12),
    (1, 13),
    (1, 14),
    (6, 11),
    (6, 15),
    (6, 16),
    (3, 13),
    (3, 17),
    (4, 18),
    (4, 19),
    (5, 11),
    (5, 15),
    (5, 19);

select 'post' as event_type, id as item_id, author_id, left(title, 40) as preview, created_at
from posts 
where published = true
union all 
select 'comment', id, author_id, left(body, 40), created_at
from comments
order by created_at desc;

CREATE INDEX idx_comments_author     ON comments(author_id);
CREATE INDEX idx_comments_created_at ON comments(created_at);

CREATE INDEX idx_posts_comments_comment ON posts_comments(comment_id);

-- авторы, у которых есть и комментарии, и посты
select a.id, a.username 
from authors a
where a.id in (
	select author_id
	from posts
	where published = true
	intersect 
	select author_id
	from comments
);

-- Есть посты, но нет комментариев
select a.id, a.username 
from authors a
where a.id in (
	select author_id
	from posts
	where published = true
	except 
	select author_id
	from comments
);

insert into authors (username, email) values ('Nikolai', '4566788888');

-- статьи по количеству просмотров внутри каждой категории
select c.name as category, p.title as title, p.views as views,
	   row_number() over w as row_num,
	   rank() over w as rnk,
	   dense_rank() over w as dense_rnk
from posts p 
join categories c on c.id = p.category_id 
where p.published = true
window w as (
	partition by p.category_id 
	order by p.views desc
);

-- создаем виртуальную таблицу, потом по ней делаем выборку
with ranked_posts as (
	select c.name as category, p.title, p.views,
	row_number() over (
		partition by p.category_id 
		order by p.views desc
	) as rn
	from posts p
	join categories c on c.id = p.category_id 
	where p.published = true
) 
select category, title, views, rn
from ranked_posts
where rn <= 2
order by category, rn;
















