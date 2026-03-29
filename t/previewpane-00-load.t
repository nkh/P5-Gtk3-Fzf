use strict ;
use warnings ;
use Test::More tests => 1 ;

eval { require Gtk3 } ;
plan skip_all => 'Gtk3 required' if $@ ;

use_ok('Gtk3::PreviewPane') ;
