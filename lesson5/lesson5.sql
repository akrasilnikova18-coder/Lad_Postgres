create table authors (
	id serial primary key,
	name varchar(100) not null,
	email varchar(100) not null unique
);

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

alter table posts add column category_id integer references categories(id) on delete set null;

insert into categories (name, slug) values
('Учебники', 'uchebniki'),
('Предметы', 'predmety');

update posts 
set category_id = 1
where id = 1;

update posts 
set category_id = 1
where id = 2;

update posts 
set category_id = 2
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

-- on delete - при удалении родительской записи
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


create index idx_posts_author on posts (author_id);

create index idx_posts_category on posts (category_id);

create index idx_posts_title on posts (title);


explain select * from posts p 
where title = 'Математика';












