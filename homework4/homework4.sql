select * from posts;
select * from authors;
select * from categories;

-- Задание 1
-- Подзапрос. Напишите запрос, который выводит все посты, у которых число просмотров выше среднего по всем постам.
-- Подсказка: среднее посчитайте подзапросом в WHERE (views > (SELECT AVG(views) FROM posts)),
-- а само среднее можно округлить через ROUND.

select title, views, (select round(avg(views), 1) from posts) as avg_views
from posts
where views > (select avg(views) from posts)
order by views desc;

-- Задание 2
-- CASE. Добавьте к выборке постов колонку с пометкой «новинка» / «обычный» / «популярный» по числу просмотров
-- (например: меньше 100 — «новинка», от 100 до 299 — «обычный», 300 и больше — «популярный»).
-- Подсказка: используйте поисковую форму CASE (без значения после CASE).

select title, views, 
	case 
		when views >= 300 then 'популярный'
		when views >= 100 then 'обычный'
		else 'новинка'
	end as popularity
from posts
order by views desc;

-- Задание 3
-- COALESCE. Выведите для каждого автора имя, email и название его «псевдонима» в соцсети. 
-- Если email отсутствует, покажите «выслать на почту нельзя»; если имени нет — «аноним». Подсказка: CONCAT + COALESCE.

select coalesce(username, 'аноним'), coalesce(email, 'выслать на почту нельзя'), concat(username, '@', 'blog.local') as nikname
from authors
order by username;

-- Задание 4
-- Функции строк/дат. Выведите заголовок поста в верхнем регистре, длину заголовка и год публикации,
-- отсортировав результат по году (по убыванию). Подсказки: UPPER, LENGTH, EXTRACT(YEAR FROM …), ORDER BY.
select upper(title), length(title) as len_title, extract(year from created_at) as year_public
from posts 
order by year_public desc;


-- Задание 5
-- Звёздочка (коррелированный подзапрос). Для каждой категории выведите её название и заголовок поста
-- с наибольшим числом просмотров внутри этой категории. Подсказка: задайте алиасы
-- (FROM posts p JOIN categories c ON p.category_id = c.id) и используйте коррелированный подзапрос
-- в WHERE вида WHERE p.views = (SELECT MAX(views) FROM posts p2 WHERE p2.category_id = p.category_id).
-- Помните: для коррелированного подзапроса явно указывайте, что сравниваете посты p из внешнего запроса
-- с постами p2 из подзапроса.

select c.name, p1.title, p1.views
from posts p1
join categories c on c.id = p1.category_id
where p1.views = (select max(views) from posts p2 where p2.category_id = p1.category_id);

-- Задание 6
-- Звёздочка (NULLIF/COALESCE, защита от деления на ноль). Для каждого автора выведите количество его постов
-- и долю опубликованных постов в процентах (только опубликованные от всех постов автора).
-- У автора без постов количество равно 0 — значит, делить на него нельзя, и это нужно обработать через NULLIF.
-- Подсказка: используйте LEFT JOIN authors → posts, количество постов посчитайте как COUNT(p.id)
-- (считаются только реальные посты, а не NULL-строки), а проценты — как
-- COALESCE(100.0 * COUNT(CASE WHEN p.is_published THEN 1 END) / NULLIF(COUNT(p.id), 0), 0).
-- Так деление на ноль превратится в NULL, а COALESCE подставит 0 для авторов без постов.

select a.username as name, count(p.id) as posts_count, p.published as published
from posts p
left join authors a on a.id = p.author_id
group by name, published 
order by name;

select a.username as name, count(p.id) as posts_count,
coalesce(100 * count(case when p.published then 1 end) / nullif(count(p.id), 0), 0) as share_procent
from posts p
left join authors a on a.id = p.author_id
group by name 
order by name;



