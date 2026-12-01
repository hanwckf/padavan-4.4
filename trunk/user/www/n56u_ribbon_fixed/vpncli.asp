<!DOCTYPE html>
<html>
<head>
<title><#Web_Title#> - <#menu6#></title>
<meta http-equiv="Content-Type" content="text/html; charset=utf-8">
<meta http-equiv="Pragma" content="no-cache">
<meta http-equiv="Expires" content="-1">

<link rel="shortcut icon" href="images/favicon.ico">
<link rel="icon" href="images/favicon.png">
<link rel="stylesheet" type="text/css" href="/bootstrap/css/bootstrap.min.css">
<link rel="stylesheet" type="text/css" href="/bootstrap/css/main.css">
<link rel="stylesheet" type="text/css" href="/bootstrap/css/engage.itoggle.css">

<script type="text/javascript" src="/jquery.js"></script>
<script type="text/javascript" src="/bootstrap/js/bootstrap.min.js"></script>
<script type="text/javascript" src="/bootstrap/js/engage.itoggle.min.js"></script>
<script type="text/javascript" src="/state.js"></script>
<script type="text/javascript" src="/general.js"></script>
<script type="text/javascript" src="/itoggle.js"></script>
<script type="text/javascript" src="/popup.js"></script>
<script>
var $j = jQuery.noConflict();

$j(document).ready(function() {
	init_itoggle('vpnc_enable', change_vpnc_enabled);

	$j("#tab_vpnc_cfg, #tab_vpnc_ssl").click(function(){
		var newHash = $j(this).attr('href').toLowerCase();
		showTab(newHash);
		return false;
	});
});

</script>
<script>

lan_ipaddr_x = '<% nvram_get_x("", "lan_ipaddr"); %>';
lan_netmask_x = '<% nvram_get_x("", "lan_netmask"); %>';
fw_enable_x = '<% nvram_get_x("", "fw_enable_x"); %>';
vpnc_state_last = '<% nvram_get_x("", "vpnc_state_t"); %>';
ip6_service = '<% nvram_get_x("", "ip6_service"); %>';

<% login_state_hook(); %>
<% openvpn_cli_cert_hook(); %>

function initial(){
	show_banner(0);
	show_menu(4, -1, 0);
	show_footer();

	if (!found_app_ovpn())
		document.form.vpnc_type.remove(2);
	else
	if (!support_ipv6() || ip6_service == ''){
		var o = document.form.vpnc_ov_prot;
		for (var i = 0; i < 4; i++) {
			o.remove(2);
		}
	}

	if (fw_enable_x == "0"){
		var o1 = document.form.vpnc_sfw;
		o1.remove(0);
		o1.remove(0);
	}

	change_vpnc_enabled();

	showTab(getHash());

	load_body();
}

function update_vpnc_status(vpnc_state){
	this.vpnc_state_last = vpnc_state;
	showhide_div('col_vpnc_state', (vpnc_state == '1' && document.form.vpnc_enable[0].checked) ? 1 : 0);
}

function applyRule(){
	if(validForm()){
		showLoading();
		
		document.form.action_mode.value = " Apply ";
		document.form.current_page.value = "/vpncli.asp";
		document.form.next_page.value = "";
		
		document.form.submit();
	}
}

function valid_rlan_subnet(oa, om){
	var ip4ra = parse_ipv4_addr(oa.value);
	var ip4rm = parse_ipv4_addr(om.value);
	if (ip4ra == null){
		alert(oa.value + " <#JS_validip#>");
		oa.focus();
		oa.select();
		return false;
	}
	if (ip4rm == null || isMask(om.value) <= 0){
		alert(om.value + " <#JS_validmask#>");
		om.focus();
		om.select();
		return false;
	}

	for (i=0;i<4;i++)
		ip4ra[i] = ip4ra[i] & ip4rm[i];
	var r_str = ip4ra[0] + '.' + ip4ra[1] + '.' + ip4ra[2] + '.' + ip4ra[3];

	if (matchSubnet2(oa.value, om.value, lan_ipaddr_x, lan_netmask_x)) {
		alert("Please set remote subnet not equal LAN subnet (" + r_str + ")!");
		oa.focus();
		oa.select();
		return false;
	}

	oa.value = r_str;

	return true;
}

function validForm(){
	if (!document.form.vpnc_enable[0].checked)
		return true;

	if(document.form.vpnc_peer.value.length < 4){
		alert("Remote host is invalid!");
		document.form.vpnc_peer.focus();
		return false;
	}

	if(!validate_string(document.form.vpnc_peer))
		return false;

	var mode = document.form.vpnc_type.value;
	if (mode == "2") {
		if(!validate_range(document.form.vpnc_ov_port, 1, 65535))
			return false;
	}
	else {
		if(!validate_range(document.form.vpnc_mtu, 1000, 1460))
			return false;
		if(!validate_range(document.form.vpnc_mru, 1000, 1460))
			return false;
		
		if (document.form.vpnc_rnet.value.length > 0)
			return valid_rlan_subnet(document.form.vpnc_rnet, document.form.vpnc_rmsk);
	}

	return true;
}

function done_validating(action){
}

function textarea_ovpn_enabled(v){
	inputCtrl(document.form['ovpncli.client.conf'], v);
	inputCtrl(document.form['ovpncli.ca.crt'], v);
	inputCtrl(document.form['ovpncli.client.crt'], v);
	inputCtrl(document.form['ovpncli.client.key'], v);
	inputCtrl(document.form['ovpncli.ta.key'], v);
}

function change_vpnc_enabled() {
	var v = document.form.vpnc_enable[0].checked;

	showhide_div('tbl_vpnc_config', v);
	showhide_div('tbl_vpnc_server', v);

	if (!v){
		showhide_div('tab_vpnc_ssl', 0);
		showhide_div('tbl_vpnc_route', 0);
		textarea_ovpn_enabled(0);
	}else{
		change_vpnc_type();
	}
}

function change_vpnc_type() {
	var mode = document.form.vpnc_type.value;
	var is_ov = (mode == "2") ? 1 : 0;

	showhide_div('row_vpnc_auth', !is_ov);
	showhide_div('row_vpnc_mppe', !is_ov);
	showhide_div('row_vpnc_pppd', !is_ov);
	showhide_div('row_vpnc_mtu', !is_ov);
	showhide_div('row_vpnc_mru', !is_ov);
	showhide_div('tbl_vpnc_route', !is_ov);

	showhide_div('row_ovpn_import', is_ov);
	showhide_div('row_vpnc_ov_port', is_ov);
	showhide_div('row_vpnc_ov_prot', is_ov);
	showhide_div('row_vpnc_ov_auth', is_ov);
	showhide_div('row_vpnc_ov_mdig', is_ov);
	showhide_div('row_vpnc_ov_ciph', is_ov);
	showhide_div('row_vpnc_ov_ncp_clist', is_ov);
	showhide_div('row_vpnc_ov_compress', is_ov);
	showhide_div('row_vpnc_ov_atls', is_ov);
	showhide_div('row_vpnc_ov_mode', is_ov);
	showhide_div('row_vpnc_ov_conf', is_ov);
	showhide_div('tab_vpnc_ssl', is_ov);
	showhide_div('certs_hint', (is_ov && !openvpn_cli_cert_found()) ? 1 : 0);

	textarea_ovpn_enabled(is_ov);

	if (is_ov) {
		change_vpnc_ov_auth();
		change_vpnc_ov_atls();
		change_vpnc_ov_mode();
	}
	else {
		showhide_div('row_vpnc_ov_cnat', 0);
		
		showhide_div('row_vpnc_user', 1);
		showhide_div('row_vpnc_pass', 1);
	}

	showhide_div('col_vpnc_state', (vpnc_state_last == '1') ? 1 : 0);
}

function change_vpnc_ov_auth() {
	var v = (document.form.vpnc_ov_auth.value == "1") ? 1 : 0;

	showhide_div('row_vpnc_user', v);
	showhide_div('row_vpnc_pass', v);
	showhide_div('row_client_key', !v);
	showhide_div('row_client_crt', !v);
}

function change_vpnc_ov_atls() {
	var v = (document.form.vpnc_ov_atls.value != "0") ? 1 : 0;

	showhide_div('row_ta_key', v);
	inputCtrl(document.form['ovpncli.ta.key'], v);
}

function change_vpnc_ov_mode() {
	showhide_div('row_vpnc_ov_cnat', (document.form.vpnc_ov_mode.value == "1") ? 0 : 1);
}

function importOVPN(input) {
	if (!input.files || !input.files[0]) return;
	var reader = new FileReader();

	reader.onload = function(e) {
		var text = e.target.result;
		var f = document.form;

		var remote = text.match(/^remote\s+([^\s]+)\s+(\d+)/m);
		if (remote) {
			if (f.vpnc_peer) f.vpnc_peer.value = remote[1];
			if (f.vpnc_ov_port) f.vpnc_ov_port.value = remote[2];
		}

		var proto = text.match(/^proto\s+(tcp|udp)/mi);
		if (proto && f.vpnc_ov_prot) {
			f.vpnc_ov_prot.value = (proto[1].toLowerCase().indexOf('tcp') !== -1) ? "1" : "0";
		}

		var dev = text.match(/^dev\s+(tun|tap)/mi);
		if (dev && f.vpnc_ov_mode) {
			f.vpnc_ov_mode.value = (dev[1].toLowerCase() === 'tap') ? "1" : "0";
			change_vpnc_ov_mode();
		}

		function getTag(tag) {
			var m = text.match(new RegExp("<" + tag + ">([\\s\\S]*?)<\\/" + tag + ">", "i"));
			return m ? m[1].trim() : "";
		}

		var ca = getTag("ca");
		var cert = getTag("cert");
		var key = getTag("key");
		var ta = getTag("tls-auth");
		var tc = getTag("tls-crypt");

		if (f["ovpncli.ca.crt"]) f["ovpncli.ca.crt"].value = ca;
		if (f["ovpncli.client.crt"]) f["ovpncli.client.crt"].value = cert;
		if (f["ovpncli.client.key"]) f["ovpncli.client.key"].value = key;

		if (text.match(/^auth-user-pass/m) && !cert && !key) {
			f.vpnc_ov_auth.value = "1";
		} else {
			f.vpnc_ov_auth.value = "0";
		}
		change_vpnc_ov_auth();

		var extraConf = [];
		if (tc) {
			if (f["ovpncli.ta.key"]) f["ovpncli.ta.key"].value = tc;
			if (f.vpnc_ov_atls) f.vpnc_ov_atls.value = "1";
			extraConf.push("tls-crypt /etc/storage/openvpn/client/ta.key");
		} else if (ta) {
			if (f["ovpncli.ta.key"]) f["ovpncli.ta.key"].value = ta;
			var kd = text.match(/^key-direction\s+(\d+)/m);
			if (f.vpnc_ov_atls) f.vpnc_ov_atls.value = (kd && kd[1] === "1") ? "2" : "1";
		} else {
			if (f["ovpncli.ta.key"]) f["ovpncli.ta.key"].value = "";
			if (f.vpnc_ov_atls) f.vpnc_ov_atls.value = "0";
		}
		change_vpnc_ov_atls();

		if (f.vpnc_ov_ncp_clist) {
			f.vpnc_ov_ncp_clist.value = "AES-256-GCM:AES-128-GCM:CHACHA20-POLY1305:AES-256-CBC:AES-128-CBC:BF-CBC";
		}
		extraConf.push("data-ciphers-fallback AES-256-CBC");

		if (text.match(/^comp-lzo/m) && f.vpnc_ov_compress) {
			f.vpnc_ov_compress.value = "2";
		} else if (text.match(/^compress\s+lz4/m) && f.vpnc_ov_compress) {
			f.vpnc_ov_compress.value = "3";
		}

		if (f["ovpncli.client.conf"]) {
			f["ovpncli.client.conf"].value = extraConf.join("\n");
		}

		showhide_div('certs_hint', 0);
		$j("#ovpn_import_msg").text("OVPN profile imported successfully! Click Apply to save.").fadeIn();
	};
	reader.readAsText(input.files[0]);
}

var arrHashes = ["cfg", "ssl"];

function showTab(curHash){
	var obj = $('tab_vpnc_'+curHash.slice(1));
	if (obj == null || obj.style.display == 'none')
		curHash = '#cfg';
	for(var i = 0; i < arrHashes.length; i++){
		if(curHash == ('#'+arrHashes[i])){
			$j('#tab_vpnc_'+arrHashes[i]).parents('li').addClass('active');
			$j('#wnd_vpnc_'+arrHashes[i]).show();
		}else{
			$j('#wnd_vpnc_'+arrHashes[i]).hide();
			$j('#tab_vpnc_'+arrHashes[i]).parents('li').removeClass('active');
		}
	}
	window.location.hash = curHash;
}

function getHash(){
	var curHash = window.location.hash.toLowerCase();
	for(var i = 0; i < arrHashes.length; i++){
		if(curHash == ('#'+arrHashes[i]))
			return curHash;
	}
	return ('#'+arrHashes[0]);
}

</script>

<style>
    .caption-bold {
        font-weight: bold;
    }
</style>

</head>

<body onload="initial();" onunload="unload_body();">
<script>
    if(get_ap_mode()){
        alert("<#page_not_support_mode_hint#>");
