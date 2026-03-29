package Gtk3::FzfWidget::Client ;

use strict ;
use warnings ;
use IO::Socket::INET ;
use JSON::PP ;
use Gtk3::FzfWidget::Messages qw(msg MSG_HTTP_FAILED) ;

our $VERSION = '0.01' ;

my $PAGE_SIZE = 400 ;

sub new
{
my ($class, %args) = @_ ;

my $self =
	{
	host => $args{host} // '127.0.0.1',
	port => $args{port},
	sock => undef,
	json => JSON::PP->new->utf8,
	} ;

return bless $self, $class ;
}

# ------------------------------------------------------------------------------

sub _connect
{
my ($self) = @_ ;

return 1 if $self->{sock} && !$self->{sock}->eof() ;

$self->{sock} = undef ;

$self->{sock} = IO::Socket::INET->new(
	PeerHost => $self->{host},
	PeerPort => $self->{port},
	Proto    => 'tcp',
	Timeout  => 2,
	) ;

unless ($self->{sock})
	{
	my $m = msg(MSG_HTTP_FAILED, "connect: $!") ;
	warn $m ;
	print STDERR $m . "\n" ;

	return 0 ;
	}

$self->{sock}->autoflush(1) ;

return 1 ;
}

# ------------------------------------------------------------------------------

sub get_state
{
my ($self) = @_ ;

$self->_connect() or return undef ;

my $resp = $self->_get("/?limit=$PAGE_SIZE&offset=0") ;
return undef unless $resp && $resp->{status} == 200 ;

my $data = eval { $self->{json}->decode($resp->{body}) } ;

if ($@)
	{
	my $m = msg(MSG_HTTP_FAILED, "JSON decode: $@") ;
	warn $m ;
	print STDERR $m . "\n" ;

	return undef ;
	}

return $data ;
}

# ------------------------------------------------------------------------------

sub get_more_matches
{
my ($self, $offset) = @_ ;

$self->_connect() or return undef ;

my $resp = $self->_get("/?limit=$PAGE_SIZE&offset=$offset") ;
return undef unless $resp && $resp->{status} == 200 ;

my $data = eval { $self->{json}->decode($resp->{body}) } ;

if ($@)
	{
	my $m = msg(MSG_HTTP_FAILED, "JSON decode: $@") ;
	warn $m ;
	print STDERR $m . "\n" ;

	return undef ;
	}

return $data->{matches} // [] ;
}

# ------------------------------------------------------------------------------

sub post_action
{
my ($self, $action) = @_ ;

$self->_connect() or return 0 ;

my $resp = $self->_post('/', $action) ;

return $resp && ($resp->{status} == 200 || $resp->{status} == 204) ;
}

# ------------------------------------------------------------------------------

sub _get
{
my ($self, $path) = @_ ;

my $sock = $self->{sock} ;

# GET must not include Content-Length — fzf rejects GET requests that have it
my $req =
	"GET $path HTTP/1.1\r\n"
	. "Host: localhost\r\n"
	. "Connection: keep-alive\r\n"
	. "\r\n" ;

my $ok = eval { print $sock $req ; 1 } ;

unless ($ok)
	{
	$self->{sock} = undef ;
	my $m = msg(MSG_HTTP_FAILED, "write: $!") ;
	warn $m ;
	print STDERR $m . "\n" ;

	return undef ;
	}

return $self->_read_response($sock) ;
}

# ------------------------------------------------------------------------------

sub _post
{
my ($self, $path, $body) = @_ ;

$body //= '' ;

my $sock = $self->{sock} ;
my $len  = length($body) ;
my $req  =
	"POST $path HTTP/1.1\r\n"
	. "Host: localhost\r\n"
	. "Content-Length: $len\r\n"
	. "Connection: keep-alive\r\n"
	. "\r\n"
	. $body ;

my $ok = eval { print $sock $req ; 1 } ;

unless ($ok)
	{
	$self->{sock} = undef ;
	my $m = msg(MSG_HTTP_FAILED, "write: $!") ;
	warn $m ;
	print STDERR $m . "\n" ;

	return undef ;
	}

return $self->_read_response($sock) ;
}

# ------------------------------------------------------------------------------

sub _read_response
{
my ($self, $sock) = @_ ;

my $status_line = $sock->getline() ;
return undef unless defined $status_line ;
$status_line =~ s/\r\n$// ;

my ($status) = $status_line =~ /HTTP\/1\.[01]\s+(\d+)/ ;
return undef unless defined $status ;

my %headers ;

while (my $line = $sock->getline())
	{
	$line =~ s/\r\n$// ;
	last if $line eq '' ;
	my ($k, $v) = split(/:\s*/, $line, 2) ;
	$headers{lc $k} = $v // '' ;
	}

my $body = '' ;

if (my $clen = $headers{'content-length'})
	{
	my $got = read($sock, $body, $clen + 0) ;

	unless (defined $got && $got == ($clen + 0))
		{
		my $m = msg(MSG_HTTP_FAILED, 'short body read') ;
		warn $m ;
		print STDERR $m . "\n" ;

		return undef ;
		}
	}

return { status => $status + 0, headers => \%headers, body => $body } ;
}

# ------------------------------------------------------------------------------

sub disconnect
{
my ($self) = @_ ;

if ($self->{sock})
	{
	$self->{sock}->close() ;
	$self->{sock} = undef ;
	}
}

1 ;
