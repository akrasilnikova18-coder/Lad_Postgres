-- Задание 1
-- Спроектировать схему «блог» полностью (authors, posts, categories, tags, post_tags) в одной БД blog:
-- правильные первичные ключи, внешние ключи для связей 1:N и M:N, промежуточная таблица с составным первичным ключом.
-- Записать все CREATE TABLE в файл lesson5.sql.

-- Задание 2
-- Добавить ограничения: NOT NULL на обязательные поля, UNIQUE на email, slug, name тегов;
-- CHECK на неотрицательный views и диапазон rating (0–5). Данные, нарушающие ограничения, должны не вставляться
-- (проверьте на паре примеров).

-- Задание 3
-- Задать осознанное ON DELETE для каждого внешнего ключа и письменно (комментарием в файле)
-- объяснить выбор: почему для автора — RESTRICT, для категории — SET NULL, для связей постов и тегов — CASCADE.

-- Задание 4
-- Создать индексы на все внешние ключи и на часто искомые колонки (title). Использовать CREATE INDEX;
-- приложить пару запросов с SELECT, которые эти индексы ускоряют.


create table authors (
	id serial primary key,
	name varchar(100) not null,
	email varchar(100) not null unique
);

-- Для автора on delete restrict, чтобы сначала удалялись посты, а потом уже сам автор
create table posts (
	id serial primary key,
	title varchar(250) not null,
	content text not null,
	author_id integer not null references authors(id) on delete restrict
);

insert into authors (name, email) values
('Anna', '45667'),
('Egor', '95657');

insert into posts (title, content, author_id) values 
('Русский язык', 'Мой первый пост', 1),
('Математика', 'Мой второй пост', 2),
('История', 'Мой третий пост', 1),
('Алгебра', 'Мой четвертый пост', 2);

select p.title, a.name as author
from posts p
join authors a on a.id = p.author_id;

create table categories (
	id serial primary key,
	name varchar(50) not null,
	slug varchar(100) not null unique
);

-- Для категории выбран set null, чтобы при удалении категории не удалялись связанные с ней посты
alter table posts add column category_id integer references categories(id) on delete set null;

insert into categories (name, slug) values
('Учебники', 'uchebniki'),
('Предметы', 'predmety');

insert into categories (name, slug) values
('Факультативы', 'facultatives'),
('Предметы', 'predmety');

update posts 
set category_id = 1
where id = 1;

update posts 
set category_id = 1
where id = 2;

update posts 
set category_id = 3
where id = 3;

select p.title, c.name as category
from posts p
left join categories c on c.id = p.category_id;

delete from categories 
where id = 2;

create table tags (
	id serial primary key,
	name varchar(100) not null
);

-- on delete - при удалении родительской записи, чтобы не было строк в зависимой таблице, у которых нет родительской записи
create table posts_tags (
	post_id integer not null references posts(id) on delete cascade,
	tag_id integer not null references tags(id) on delete cascade,
	primary key (post_id, tag_id)
);

insert into tags (name) values 
('обучение'), ('справочник'), ('информация'), ('важное');

insert into posts_tags (post_id, tag_id) values 
(1, 1),
(1, 2),
(2, 3),
(3, 3),
(4, 4);

select p.title as title, t.name as tag
from posts p 
join posts_tags pt on pt.post_id = p.id
join tags t on t.id = pt.tag_id
order by title, tag;

select t.name as tag, count(pt.post_id) as count_posts
from tags t 
left join posts_tags pt on pt.tag_id = t.id
group by tag
order by count_posts desc;


alter table posts add column views integer;

alter table posts add constraint chk_views_not_negative check (views >= 0);

alter table posts add column rating numeric(3,1);

alter table posts add constraint chk_rating_range check (rating between 0 and 5);

alter table posts add constraint uq_author_title unique (author_id, title);

alter table tags add constraint uq_name unique (name);


create index idx_posts_author on posts (author_id);

create index idx_posts_category on posts (category_id);

create index idx_posts_title on posts (title);

-- Правильный пример
update posts p 
set rating = 3
where id = 1;

-- Неправильный пример
update posts p 
set rating = 100
where id = 1;

-- Правильный пример
update posts p 
set views = 567
where id = 1;

-- Неправильный пример
update posts p 
set views = -5
where id = 1;

-- Примеры запросов с индексами
select * from posts;

-- Найти все статьи автора с идентификатором 2
select * from posts where author_id = 2;

-- Найти имя автора и его посты
select a.name as author, p.title as title
from authors a 
join posts p on p.author_id = a.id
where a.id = 2;

select * from categories;

-- Найти статьи определённой категории
select c.name as category, p.title as title
from posts p 
join categories c on c.id = p.category_id 
where c.id = 3;

-- Вывести названия статей и соответствующих категорий
select p.title as title, c.name as category
from posts p 
left join categories c on c.id = p.category_id 
order by title desc;

-- Задание 5
-- Звёздочка: возьмите нарушающий нормализацию пример (например, bad_posts с авторами и тегами в одной ячейке)
-- и приведите его к 3НФ. Покажите два варианта: исходную «плохую» таблицу и нормализованную. Письменно объясните,
-- какие именно нарушения (1НФ/2НФ/3НФ) были и как они исправлены. Отдельно приведите пример осознанной денормализации
-- и объясните, зачем она могла бы понадобиться.

create table bad_posts (
	id serial primary key,
	title varchar(250) not null,
	content text not null,
	author varchar(100) not null,
	tags varchar(255) not null
);

insert into bad_posts (title, content, author, tags) values 
('Первый пост', 'Мой первый пост', 'Анна', 'новости, как пользоваться, рецепты'),
('Второй пост', 'Мой второй пост', 'анна', 'новости, блог');

select * from bad_posts;

-- Должен найти оба поста, а нашел один, так как имя автора написано по-разному
select author, title, content 
from bad_posts
where author = 'Анна';

-- Сложно искать по тегам
select author, title, content, tags 
from bad_posts
where tags like '%новости%';

-- Нарушения: 
-- 1НФ: каждое поле должно содержать одно атомарное значение, а не список отдельных значений.
-- В нашем примере нарушением является колонка tags.
-- 2НФ и 3НФ в том виде, в каком есть сейчас, таблица не нарушает, но, если нужно будет добавить
-- еще поля, например, адрес электронной почты автора, то будут нарушены 2НФ и 3НФ.

-- Исправленный вариант (код не применяла, так как в базе уже есть таблицы с постами, категориями и тегами)

create table authors (
	id serial primary key,
	name varchar(100) not null
);

-- Для автора on delete restrict, чтобы сначала удалялись посты, а потом уже сам автор
create table posts (
	id serial primary key,
	title varchar(250) not null,
	content text not null,
	author_id integer not null references authors(id) on delete restrict
);

create table tags (
	id serial primary key,
	name varchar(100) not null
);

-- on delete - при удалении родительской записи, чтобы не было строк в зависимой таблице, у которых нет родительской записи
create table posts_tags (
	post_id integer not null references posts(id) on delete cascade,
	tag_id integer not null references tags(id) on delete cascade,
	primary key (post_id, tag_id)
);

-- Пример осознанной денормализации. Если какое-то значение нужно подсчитывать часто, например, количество тегов,
-- и если в базе много строк, то можно добавить еще одну колонку - количество тегов, тогда запрос будет проще и быстрее
-- Но тут вопрос актуализации данных, если добавится тег, но нужно изменить свойство в таблице постов

alter table posts add column tags_count integer not null default 0 check (tags_count >= 0);

update posts p
set tags_count = (
    select count(*)
    from post_tags pt
    where pt.post_id = p.id
);

select title, tags_count from posts order by title;

-- Задание 6
-- Звёздочка: протестируйте разные ON DELETE на маленьких примерах. Создайте три копии одной пары таблиц
-- с RESTRICT, CASCADE, SET NULL, вставьте данные и удалите «родителя» в каждом случае.
-- Запишите, что произошло с «зависимыми» строками (ошибка / удаление / NULL) для каждого из трёх вариантов.

create table authors_restrict (
	id serial primary key,
	name varchar(100) not null
);

create table posts_restrict (
	id serial primary key,
	title varchar(250) not null,
	content text not null,
	author_id integer not null references authors_restrict(id) on delete restrict
);

insert into authors_restrict (name) values ('Nikita'), ('Nataly');

insert into posts_restrict (title, content, author_id) values 
	('Первый пост', 'Мой первый пост', 1),
    ('Второй пост', 'Мой второй пост', 1),
    ('Третий пост', 'Мой третий пост', 2);

select a.name as author, p.title as title
from authors_restrict a 
join posts_restrict p on p.author_id = a.id;

delete from authors_restrict where id = 1;
-- Не дает удалить автора, так как с ним связаны две статьи

create table authors_cascade (
	id serial primary key,
	name varchar(100) not null
);

create table posts_cascade (
	id serial primary key,
	title varchar(250) not null,
	content text not null,
	author_id integer not null references authors_cascade(id) on delete cascade
);

insert into authors_cascade (name) values ('Nikita1'), ('Nataly1');

insert into posts_cascade (title, content, author_id) values 
	('Первый пост', 'Мой первый пост', 1),
    ('Второй пост', 'Мой второй пост', 1),
    ('Третий пост', 'Мой третий пост', 2);

select a.name as author, p.title as title
from authors_cascade a 
join posts_cascade p on p.author_id = a.id;

delete from authors_cascade where id = 1;
-- Удалил автора вместе с постами


create table authors_set_null (
	id serial primary key,
	name varchar(100) not null
);

alter table authors_set_null
alter column name drop not null;

create table posts_set_null (
	id serial primary key,
	title varchar(250) not null,
	content text not null,
	author_id integer not null references authors_set_null(id) on delete set null
);

alter table posts_set_null
alter column author_id drop not null;

insert into authors_set_null (name) values ('Nikita2'), ('Nataly2');

insert into posts_set_null (title, content, author_id) values 
	('Первый пост', 'Мой первый пост', 1),
    ('Второй пост', 'Мой второй пост', 1),
    ('Третий пост', 'Мой третий пост', 2);

select a.name as author, p.title as title
from posts_set_null p 
left join authors_set_null a on a.id = p.author_id;

delete from authors_set_null where id = 1;
-- Удалил только автора, посты остались






