'use strict';
'require baseclass';
'require rpc';
'require uci';

var callPonPloam = rpc.declare({
	object: 'xpon.agent',
	method: 'ploam',
	params: [ 'device' ]
});

var callPonHw = rpc.declare({
	object: 'xpon.agent',
	method: 'hw_status',
	params: [ 'device' ]
});

var callPonTel = rpc.declare({
	object: 'xpon.agent',
	method: 'telemetry',
	params: [ 'device' ]
});

var callPonStatus = rpc.declare({
	object: 'xpon.agent',
	method: 'status',
	params: [ 'device' ]
});

var callPonOmci = rpc.declare({
	object: 'xpon.agent',
	method: 'omci_status',
	params: [ 'device' ]
});

/*
 * PON status in the shape the pages expect (was omci.agent status; 0.6.0 only
 * carries xpon.agent). Same mapping as rpcd's alphawrt.fibre pon_status().
 */
function callOmciStatus(dev) {
	function ok(p) { return p.catch(function() { return {}; }); }

	return Promise.all([
		ok(callPonPloam(dev)), ok(callPonHw(dev)), ok(callPonTel(dev)),
		ok(callPonStatus(dev)), ok(callPonOmci(dev))
	]).then(function(a) {
		var p = a[0].ploam || {}, h = a[1].hw || {}, t = a[2].telemetry || {},
		    s = a[3].status || {}, o = a[4].status || {};

		return {
			state: p.state, onu_id: (p.onu_id != null ? p.onu_id : h.onu_id), los: s.los,
			fec_downstream: h.fec_ds ? 2 : 0, fec_upstream: h.fec_us ? 2 : 0,
			channel_up: o.channel_up, mib_sync: o.mib_sync, olt_vendor: o.olt_vendor,
			agent_operational: o.operational,
			bosa_rx_power_nw: t.rx_power_nw, bosa_tx_power_nw: t.tx_power_nw,
			bosa_temperature_mc: (t.bosa_temp_mc != null ? t.bosa_temp_mc : t.temp_mc),
			bosa_voltage_uv: t.voltage_uv, bosa_bias_ua: t.bias_ua, bosa_alarms: t.alarms
		};
	});
}

/* ITU-T G.984.3 activation states */
var STATES = [ null, _('O1 Initial'), _('O2 Standby'), _('O3 Serial number'),
	_('O4 Ranging'), _('O5 Operation'), _('O6 Intermittent loss of signal'),
	_('O7 Emergency stop') ];

function dbm(nw) {
	return (nw > 0) ? '%.2f dBm'.format(10 * Math.log10(nw / 1e6)) : '-';
}

return baseclass.extend({
	title: _('Fibre (PON)'),

	load: function() {
		return Promise.all([
			L.resolveDefault(callOmciStatus(0), {}),
			uci.load('alphawrt')
		]);
	},

	/* the agent leaves the optics fields out of some replies (a partial
	 * telemetry_valid mask): keep showing the last full reading */
	optics: {},

	render: function(data) {
		var st = data[0] || {}, o = this.optics, table, fields, nodes = [];

		[ 'bosa_rx_power_nw', 'bosa_tx_power_nw', 'bosa_temperature_mc', 'bosa_bias_ua' ].forEach(function(k) {
			if (st[k] != null)
				o[k] = st[k];
		});

		/* Quick Setup lives in the Simple UI, which offers it at login */
		if (uci.get('alphawrt', 'setup', 'done') == '0') {
			nodes.push(E('div', { 'class': 'alert-message notice' }, [
				_('This box is not set up for your ISP yet.'), ' ',
				E('a', { 'href': '/#/setup' }, _('Open Quick Setup'))
			]));
		}

		if (st.state == null)
			return E([], nodes.concat(E('p', {}, _('No PON status available.'))));

		fields = [
			_('State'), STATES[st.state] || String(st.state),
			_('ONU ID'), (st.onu_id == 65535) ? _('not assigned') : String(st.onu_id),
			_('RX power (1490 nm)'), dbm(o.bosa_rx_power_nw),
			_('TX power (1310 nm)'), dbm(o.bosa_tx_power_nw),
			_('Optics temperature'), (o.bosa_temperature_mc != null) ? '%.1f °C'.format(o.bosa_temperature_mc / 1000) : '-',
			_('Laser bias'), (o.bosa_bias_ua != null) ? '%.1f mA'.format(o.bosa_bias_ua / 1000) : '-',
			_('OMCI'), st.agent_operational ? _('in service') : _('waiting for the OLT')
		];

		table = E('table', { 'class': 'table' });
		for (var i = 0; i < fields.length; i += 2)
			table.appendChild(E('tr', { 'class': 'tr' }, [
				E('td', { 'class': 'td left', 'width': '33%' }, [ fields[i] ]),
				E('td', { 'class': 'td left' }, [ fields[i + 1] ])
			]));

		nodes.push(table);
		return E([], nodes);
	}
});
