#!perl -T

use strict;
use warnings;
use Test::More tests => 8;
use Log::Fine::Formatter::Template;
use Log::Fine::Levels::Syslog;

for my $effective (0, 1) {
        local $ENV{GID}  = '123';
        local $ENV{EGID} = '456';
        my $gid = $effective ? $) : $(;
        my $expected = $^O =~ /MSWin32/ ? ($effective ? '456' : '123')
            : (getgrgid((split(' ', $gid))[0]) || 'nogroup');
        my (@warnings, $formatted);
        {
                local $SIG{__WARN__} = sub { push @warnings, @_ };
                my $group = Log::Fine::Formatter::Template->new(
                        template         => 'grp=[%%GROUP%%] msg=[%%MSG%%]',
                        use_effective_id => $effective,
                );
                $formatted = $group->format(INFO, 'hello', 0);
        }
        is($formatted, "grp=[$expected] msg=[hello]", "group for use_effective_id=$effective");
        is(scalar @warnings, 0, 'no formatting warnings');
}

my $count = 0;
my $formatter = Log::Fine::Formatter::Template->new(
        template => '%%LEVEL%% [%%FoO%%] [%%MSG%%] %%foo%% [%%msg%%]',
        custom_placeholders => { foo => sub { ++$count; 'literal %%MSG%%' } },
);
my $msg = 'user %%FOO%% %%LEVEL%% %%MSG%%';
is($formatter->format(INFO, $msg, 0),
   "INFO [literal %%MSG%%] [$msg] literal %%MSG%% [$msg]",
   'message and callback output stay literal');
is($count, 1, 'one call per placeholder');

my $repeated = Log::Fine::Formatter::Template->new(template => '%%MSG%%%%msg%%');
is($repeated->format(INFO, 'x', 0), 'xx', 'adjacent message tokens');
is($repeated->format(INFO, '', 0), '', 'empty message');
