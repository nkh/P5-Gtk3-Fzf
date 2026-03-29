#!/usr/bin/perl

# Example 26 — Solarized light theme.
#
# Demonstrates:
#   - solarized-light theme with warm background
#   - Overriding one color key (cursor_bg) while keeping the rest of the theme

use strict ;
use warnings ;
use lib '../lib' ;
use Gtk3 -init ;
use Gtk3::FzfWidget ;

Gtk3->init() ;

my @items = map { "item $_" } 1 .. 20 ;

my $win = Gtk3::Window->new('toplevel') ;
$win->set_title('26 - solarized light') ;
$win->signal_connect(destroy => sub { Gtk3->main_quit() }) ;

my $widget = Gtk3::FzfWidget->new(
	items  => \@items,
	config =>
		{
		theme  => 'solarized-light',

		# Override just the cursor background while keeping all other
		# solarized-light colors intact
		colors => { cursor_bg => '#b58900' },

		on_confirm => sub
			{
			my ($w, $sel, $query) = @_ ;
			print "$_->[0]\n" for @$sel ;
			Gtk3->main_quit() ;
			},
		on_cancel  => sub { Gtk3->main_quit() },
		},
	) ;

$win->add($widget) ;
$win->show_all() ;
Gtk3->main() ;
