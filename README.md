Sitebrew
====

Sitebrew static site generator.

Installation
----

    cpanm git@github.com:gugod/sitebrew.git

Features
----

- Authoring with markdown, produce HTML.
- The URL path is the dir path of markdown file.
- The content (and HTML) is organized in-place. The same PATH as their URLs.
- The content dir could be seperated, or the same as HTML.
- Markdown files can optionally have metadata, which is available in templates.
- xslate is the templating engine of choice.
- generate atom feed

GitHub Wiki authors
----

Set `github_wiki: true` in `.sitebrew/config.yml` to use the author of the
latest Git commit that changed each Markdown file. Sitebrew looks up the
name in the file's own repository, so `content` can link to a separate
wiki checkout.

In `views/article.tx`, use `$article.author` to show a byline.

    : if $article.author {
    <p>By <: $article.author :></p>
    : }

Atom entries use the same name. With wiki mode off or no Git history
available, the page author is unset and Atom keeps using `$USER`.

Examples
----

- See https://github.com/gugod/www.perlbrew.pl

Licence
----

CC0

