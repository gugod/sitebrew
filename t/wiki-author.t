use v5.40;
use utf8;
use Test::More;
use Cwd qw(getcwd);
use Encode qw(encode_utf8);
use File::Temp qw(tempdir);
use File::Path qw(make_path);
use IO::All -utf8;
use XML::Atom ();
use XML::Feed;
use Sitebrew;
use Sitebrew::App::Command::one;
use Sitebrew::App::Command::build_atom;

plan skip_all => 'Git is needed to test wiki authors' if system('git', '--version');

my $cwd = getcwd;
my $site = tempdir(CLEANUP => 1);
chdir $site or die $!;
END { chdir $cwd if defined $cwd }

make_path(qw(.sitebrew views content public));
io('.sitebrew/config.yml')->print(<<'YAML');
title: Test
url_base: https://example.org/
github_wiki: true
YAML
io('views/article.tx')->print(<<'VIEW');
: if $article.author {
By <: $article.author :>
: }
VIEW

local %ENV = %ENV;
delete @ENV{grep { /^GIT_/ } keys %ENV};
$ENV{USER} = 'builder';
$ENV{GIT_COMMITTER_NAME} = 'Committer';
$ENV{GIT_COMMITTER_EMAIL} = 'committer@example.org';
$ENV{GIT_AUTHOR_EMAIL} = 'writer@example.org';
sub git {
    system('git', '-C', 'content', '-c', 'commit.gpgSign=false', @_) == 0 or die "git @_ failed";
}

git('init', '-q');
io('content/First Page.md')->print("# First\n\nHello\n");
io('content/Second.md')->print("# Second\n\nFirst draft\n");
$ENV{GIT_AUTHOR_NAME} = 'Alice';
git('add', '.');
git('commit', '-qm', 'Initial pages');

io('content/Second.md')->print("# Second\n\nHello\n");
$ENV{GIT_AUTHOR_NAME} = encode_utf8('Renée & Co');
git('add', '.');
git('commit', '-qm', 'Edit second page');
io('content/Draft.md')->print("# Draft\n\nUntracked\n");

sub byline {
    Sitebrew::App::Command::one::execute(undef, {}, ['content/Second.md']);
    return io('public/Second.html')->all;
}

is byline(), "By Renée &amp; Co\n", 'template gets the escaped author name';

sub feed_authors {
    Sitebrew::App::Command::build_atom::execute(undef, {});
    local $XML::Atom::ForceUnicode = 1;
    my $feed = XML::Feed->parse('public/atom.xml') or die XML::Feed->errstr;
    return { map { $_->title => $_->author } $feed->entries };
}

is_deeply feed_authors(), {
    First => 'Alice', Second => 'Renée & Co', Draft => 'builder',
}, 'each entry uses its own author, with a fallback for untracked files';

{
    local $ENV{PATH} = '';
    is feed_authors()->{First}, 'builder', 'the feed still builds without Git';
}

Sitebrew->config(Sitebrew::Config->new(url_base => 'https://example.org/', title => 'Test'));
is byline(), '', 'ordinary sites do not show Git authors';
is feed_authors()->{First}, 'builder', 'ordinary sites keep the original feed author';

done_testing;
