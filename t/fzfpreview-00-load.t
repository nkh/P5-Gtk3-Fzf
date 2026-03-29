use strict ;
use warnings ;
use Test::More tests => 1 ;

eval { require Gtk3 } ;
plan skip_all => 'Gtk3 required' if $@ ;

eval { require IO::Pty } ;
plan skip_all => 'IO::Pty required' if $@ ;

use_ok('Gtk3::FzfPreview') ;
