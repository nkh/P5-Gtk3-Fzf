#!/usr/bin/perl

# Example 25 — Custom debounce table for a large item set.
#
# Demonstrates:
#   - debounce_table: controls how long the widget waits after a keystroke
#     before sending the query to fzf
#   - Larger lists benefit from longer debounce to reduce network calls
#   - Format: arrayref of [threshold, ms] pairs; last row uses undef threshold
#     to mean "all remaining sizes"

use strict ;
use warnings ;
use lib '../lib' ;
use Gtk3 -init ;
use Gtk3::FzfWidget ;

Gtk3->init() ;

my @items = map { "entry_$_" } 1 .. 5000 ;

my $win = Gtk3::Window->new('toplevel') ;
$win->set_title('25 - custom debounce table') ;
$win->signal_connect(destroy => sub { Gtk3->main_quit() }) ;

my $widget = Gtk3::FzfWidget->new(
	items  => \@items,
	config =>
		{
		theme  => 'dark',

		# Custom debounce table tuned for large lists:
		# fewer than 1000 items: 20ms (very fast)
		# fewer than 5000 items: 150ms
		# anything larger:       400ms
		debounce_table =>
			[
			[  1000,  20],
			[  5000, 150],
			[ undef, 400],
			],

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
