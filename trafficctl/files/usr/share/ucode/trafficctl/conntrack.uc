// SPDX-License-Identifier: Apache-2.0
'use strict';

// trafficctl.conntrack: one conntrack reader for standard OpenWrt and custom
// builds without CONFIG_NF_CONNTRACK_PROCFS.
//
// Standard OpenWrt exposes the conntrack table as /proc/net/nf_conntrack and
// every parser in trafficctl expects that exact line format ("ipv4     2 tcp
// ..."). The Rongyue E5 (Unisoc UMS9621, 6.18.54-e5* / e5-sleep*) is built
// without NF_CONNTRACK_PROCFS, so that file does not exist even though
// conntrack accounting and the `conntrack` netlink utility work normally.
// Reading `conntrack -L` and prepending the family word procfs would have
// printed keeps all of the existing parsers unchanged on E5.
//
// trafficctl.main.conntrack_source: auto (default) | proc | netlink

import { popen, stat } from 'fs';
import * as lib from 'trafficctl.lib';

const PROC_CONNTRACK = '/proc/net/nf_conntrack';
const CHUNK = 65536;

function configured_source() {
	let s = lib.uci_get('trafficctl', 'main', 'conntrack_source');
	return (s == 'proc' || s == 'netlink') ? s : 'auto';
}

function proc_ready() {
	let st = stat(lib.path(PROC_CONNTRACK));
	return st != null && st.type == 'file' && st.size > 0;
}

// The family word procfs prints before "tcp 6 ...": ct_parse() reads the
// protocol from ' tcp ' / ' udp ' in the header before the first ' src='.
function proc_line(l) {
	let p = index(l, ' src=');
	if (p < 0 || match(l, /^[ \t]*(ipv4|ipv6)[ \t]/))
		return l;
	let rest = substr(l, p + 5), sp = index(rest, ' '), colon = index(rest, ':');
	let v6 = colon >= 0 && (sp < 0 || colon < sp);
	return (v6 ? 'ipv6    10 ' : 'ipv4     2 ') + l;
}

// Stream the netlink dump in chunks, like lib.each_line() does for a file:
// a 16k-entry table never needs to be held in memory all at once.
function each_netlink_line(fn) {
	let p = popen('{ conntrack -L 2>/dev/null; } 2>/dev/null </dev/null');
	if (!p)
		return false;
	let rest = '', c;
	while (length(c = p.read(CHUNK))) {
		let l = split(rest + c, '\n');
		rest = pop(l);
		for (let x in l)
			if (x != '')
				fn(proc_line(x));
	}
	p.close();
	if (rest != '')
		fn(proc_line(rest));
	return true;
}

// fn(line) for every conntrack entry, in /proc/net/nf_conntrack format.
// Returns false when no source could be read.
function each_line(fn) {
	let mode = configured_source();
	if (mode != 'netlink' && proc_ready())
		return lib.each_line(PROC_CONNTRACK, fn);
	return each_netlink_line(fn);
}

// 'proc' or 'netlink': the source actually in use, for diagnostics.
function active_source() {
	return (configured_source() != 'netlink' && proc_ready()) ? 'proc' : 'netlink';
}

export { each_line, active_source, configured_source };
