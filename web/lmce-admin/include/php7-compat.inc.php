<?php
/*
 * php7-compat.inc.php - LinuxMCE revival (SysAdmin, 2026-12-23)
 * Compatibility layer so the PHP 5 era pluto-website-admin runs on PHP 7.0 (Ubuntu 16.04).
 * Loaded for every request under /lmce-admin via "php_value auto_prepend_file" in .htaccess.
 * Provides the ext/mysql API on top of mysqli, plus ereg()/eregi()/split() on top of PCRE.
 * Remove this file and the auto_prepend line to fully revert.
 */
if (defined('LMCE_PHP7_COMPAT')) return;
define('LMCE_PHP7_COMPAT', true);

/* ---------------- ext/mysql emulation over mysqli ---------------- */
if (!extension_loaded('mysql') && extension_loaded('mysqli')) {

	if (!defined('MYSQL_ASSOC')) define('MYSQL_ASSOC', MYSQLI_ASSOC);
	if (!defined('MYSQL_NUM'))   define('MYSQL_NUM', MYSQLI_NUM);
	if (!defined('MYSQL_BOTH'))  define('MYSQL_BOTH', MYSQLI_BOTH);
	if (!defined('MYSQL_CLIENT_COMPRESS')) define('MYSQL_CLIENT_COMPRESS', MYSQLI_CLIENT_COMPRESS);
	if (!defined('MYSQL_CLIENT_SSL'))      define('MYSQL_CLIENT_SSL', MYSQLI_CLIENT_SSL);
	if (!defined('MYSQL_CLIENT_INTERACTIVE')) define('MYSQL_CLIENT_INTERACTIVE', MYSQLI_CLIENT_INTERACTIVE);
	if (!defined('MYSQL_CLIENT_IGNORE_SPACE')) define('MYSQL_CLIENT_IGNORE_SPACE', MYSQLI_CLIENT_IGNORE_SPACE);

	mysqli_report(MYSQLI_REPORT_OFF);

	function _lmce_mysql_state($key = null, $value = null, $set = false) {
		static $state = array('last' => null, 'err' => '', 'errno' => 0, 'pool' => array());
		if ($set) { $state[$key] = $value; }
		return $key === null ? $state : $state[$key];
	}

	function _lmce_mysql_link($link = null) {
		if ($link instanceof mysqli) return $link;
		$last = _lmce_mysql_state('last');
		return ($last instanceof mysqli) ? $last : null;
	}

	function _lmce_mysql_connect($server, $username, $password, $new_link, $flags, $persistent) {
		$server = ($server === null || $server === '') ? ini_get('mysqli.default_host') : $server;
		if ($username === null) $username = ini_get('mysqli.default_user');
		if ($password === null) $password = ini_get('mysqli.default_pw');
		$port = null; $socket = null; $host = $server;
		if (strpos($host, ':') !== false && $host[0] !== '/') {
			list($h, $rest) = explode(':', $host, 2);
			if ($rest !== '' && ctype_digit($rest)) { $port = (int)$rest; $host = $h; }
			elseif ($rest !== '') { $socket = $rest; $host = $h; }
		}
		if ($host === '') $host = 'localhost';
		// Ubuntu 16.04 MySQL 5.7: root@localhost uses auth_socket, so Apache (www-data) is denied via the
		// unix socket. Only root is switched to TCP 127.0.0.1 (root@127.0.0.1 uses the empty password from
		// pluto.conf); other DB users (plutosecurity, transmission, ...) only exist as 'user'@'localhost'.
		if ($host === 'localhost' && $socket === null && $username === 'root') $host = '127.0.0.1';
		$key = $host . '|' . $port . '|' . $socket . '|' . $username . '|' . $password;
		$pool = _lmce_mysql_state('pool');
		if (!$new_link && !$persistent && isset($pool[$key]) && $pool[$key] instanceof mysqli) {
			_lmce_mysql_state('last', $pool[$key], true);
			return $pool[$key];
		}
		$mysqli = mysqli_init();
		if ($flags) { /* client flags other than compression are not commonly used here */ }
		$target = ($persistent ? 'p:' : '') . $host;
		$ok = @mysqli_real_connect($mysqli, $target, $username, $password, null, $port, $socket,
			($flags & MYSQL_CLIENT_COMPRESS) ? MYSQLI_CLIENT_COMPRESS : 0);
		if (!$ok) {
			_lmce_mysql_state('err', mysqli_connect_error(), true);
			_lmce_mysql_state('errno', mysqli_connect_errno(), true);
			return false;
		}
		if (!$persistent) { $pool[$key] = $mysqli; _lmce_mysql_state('pool', $pool, true); }
		_lmce_mysql_state('last', $mysqli, true);
		return $mysqli;
	}

	function mysql_connect($server = null, $username = null, $password = null, $new_link = false, $client_flags = 0) {
		return _lmce_mysql_connect($server, $username, $password, $new_link, $client_flags, false);
	}
	function mysql_pconnect($server = null, $username = null, $password = null, $client_flags = 0) {
		return _lmce_mysql_connect($server, $username, $password, false, $client_flags, true);
	}
	function mysql_select_db($database_name, $link = null) {
		$l = _lmce_mysql_link($link); if (!$l) return false;
		return mysqli_select_db($l, $database_name);
	}
	function mysql_selectdb($database_name, $link = null) { return mysql_select_db($database_name, $link); }
	function mysql_query($query, $link = null) {
		$l = _lmce_mysql_link($link); if (!$l) return false;
		return mysqli_query($l, $query);
	}
	function mysql_unbuffered_query($query, $link = null) {
		$l = _lmce_mysql_link($link); if (!$l) return false;
		return mysqli_query($l, $query, MYSQLI_USE_RESULT);
	}
	function mysql_db_query($database, $query, $link = null) {
		if (!mysql_select_db($database, $link)) return false;
		return mysql_query($query, $link);
	}
	function mysql_error($link = null) {
		$l = _lmce_mysql_link($link);
		if (!$l) return _lmce_mysql_state('err');
		return mysqli_error($l);
	}
	function mysql_errno($link = null) {
		$l = _lmce_mysql_link($link);
		if (!$l) return _lmce_mysql_state('errno');
		return mysqli_errno($l);
	}
	function mysql_real_escape_string($unescaped_string, $link = null) {
		$l = _lmce_mysql_link($link);
		if (!$l) return addslashes($unescaped_string);
		return mysqli_real_escape_string($l, $unescaped_string);
	}
	function mysql_escape_string($unescaped_string) {
		$l = _lmce_mysql_link(null);
		if (!$l) return addslashes($unescaped_string);
		return mysqli_real_escape_string($l, $unescaped_string);
	}
	function mysql_fetch_array($result, $result_type = MYSQL_BOTH) {
		if (!($result instanceof mysqli_result)) return false;
		$row = mysqli_fetch_array($result, $result_type);
		return $row === null ? false : $row;
	}
	function mysql_fetch_assoc($result) {
		if (!($result instanceof mysqli_result)) return false;
		$row = mysqli_fetch_assoc($result);
		return $row === null ? false : $row;
	}
	function mysql_fetch_row($result) {
		if (!($result instanceof mysqli_result)) return false;
		$row = mysqli_fetch_row($result);
		return $row === null ? false : $row;
	}
	function mysql_fetch_object($result, $class_name = null, $params = null) {
		if (!($result instanceof mysqli_result)) return false;
		if ($class_name === null) $o = mysqli_fetch_object($result);
		elseif ($params === null) $o = mysqli_fetch_object($result, $class_name);
		else $o = mysqli_fetch_object($result, $class_name, $params);
		return $o === null ? false : $o;
	}
	function mysql_fetch_field($result, $field_offset = 0) {
		if (!($result instanceof mysqli_result)) return false;
		if (!mysqli_field_seek($result, $field_offset)) return false;
		$f = mysqli_fetch_field($result);
		if (!$f) return false;
		$o = new stdClass();
		$o->name = $f->name; $o->table = $f->table; $o->def = $f->def;
		$o->max_length = $f->max_length; $o->not_null = ($f->flags & MYSQLI_NOT_NULL_FLAG) ? 1 : 0;
		$o->primary_key = ($f->flags & MYSQLI_PRI_KEY_FLAG) ? 1 : 0;
		$o->multiple_key = ($f->flags & MYSQLI_MULTIPLE_KEY_FLAG) ? 1 : 0;
		$o->unique_key = ($f->flags & MYSQLI_UNIQUE_KEY_FLAG) ? 1 : 0;
		$o->numeric = ($f->flags & MYSQLI_NUM_FLAG) ? 1 : 0;
		$o->blob = ($f->flags & MYSQLI_BLOB_FLAG) ? 1 : 0;
		$o->unsigned = ($f->flags & MYSQLI_UNSIGNED_FLAG) ? 1 : 0;
		$o->zerofill = ($f->flags & MYSQLI_ZEROFILL_FLAG) ? 1 : 0;
		$t = $f->type;
		if ($t == MYSQLI_TYPE_TINY || $t == MYSQLI_TYPE_SHORT || $t == MYSQLI_TYPE_INT24 || $t == MYSQLI_TYPE_LONG) $o->type = 'int';
		elseif ($t == MYSQLI_TYPE_LONGLONG) $o->type = 'int';
		elseif ($t == MYSQLI_TYPE_FLOAT || $t == MYSQLI_TYPE_DOUBLE || $t == MYSQLI_TYPE_DECIMAL || $t == MYSQLI_TYPE_NEWDECIMAL) $o->type = 'real';
		elseif ($t == MYSQLI_TYPE_TIMESTAMP) $o->type = 'timestamp';
		elseif ($t == MYSQLI_TYPE_DATE || $t == MYSQLI_TYPE_NEWDATE) $o->type = 'date';
		elseif ($t == MYSQLI_TYPE_TIME) $o->type = 'time';
		elseif ($t == MYSQLI_TYPE_DATETIME) $o->type = 'datetime';
		elseif ($t == MYSQLI_TYPE_YEAR) $o->type = 'year';
		elseif ($t == MYSQLI_TYPE_BLOB || $t == MYSQLI_TYPE_TINY_BLOB || $t == MYSQLI_TYPE_MEDIUM_BLOB || $t == MYSQLI_TYPE_LONG_BLOB) $o->type = 'blob';
		elseif ($t == MYSQLI_TYPE_SET) $o->type = 'set';
		elseif ($t == MYSQLI_TYPE_ENUM) $o->type = 'enum';
		elseif ($t == MYSQLI_TYPE_NULL) $o->type = 'null';
		else $o->type = 'string';
		return $o;
	}
	function mysql_field_flags($result, $field_offset) {
		if (!($result instanceof mysqli_result)) return false;
		$f = mysqli_fetch_field_direct($result, $field_offset); if (!$f) return false;
		$flags = array();
		if ($f->flags & MYSQLI_NOT_NULL_FLAG) $flags[] = 'not_null';
		if ($f->flags & MYSQLI_PRI_KEY_FLAG) $flags[] = 'primary_key';
		if ($f->flags & MYSQLI_UNIQUE_KEY_FLAG) $flags[] = 'unique_key';
		if ($f->flags & MYSQLI_MULTIPLE_KEY_FLAG) $flags[] = 'multiple_key';
		if ($f->flags & MYSQLI_BLOB_FLAG) $flags[] = 'blob';
		if ($f->flags & MYSQLI_UNSIGNED_FLAG) $flags[] = 'unsigned';
		if ($f->flags & MYSQLI_ZEROFILL_FLAG) $flags[] = 'zerofill';
		if ($f->flags & MYSQLI_BINARY_FLAG) $flags[] = 'binary';
		if ($f->flags & MYSQLI_ENUM_FLAG) $flags[] = 'enum';
		if ($f->flags & MYSQLI_SET_FLAG) $flags[] = 'set';
		if ($f->flags & MYSQLI_AUTO_INCREMENT_FLAG) $flags[] = 'auto_increment';
		if ($f->flags & MYSQLI_TIMESTAMP_FLAG) $flags[] = 'timestamp';
		return implode(' ', $flags);
	}
	function mysql_field_len($result, $field_offset) {
		if (!($result instanceof mysqli_result)) return false;
		$f = mysqli_fetch_field_direct($result, $field_offset);
		return $f ? $f->length : false;
	}
	function mysql_field_name($result, $field_offset) {
		if (!($result instanceof mysqli_result)) return false;
		$f = mysqli_fetch_field_direct($result, $field_offset);
		return $f ? $f->name : false;
	}
	function mysql_field_type($result, $field_offset) {
		$f = mysql_fetch_field($result, $field_offset);
		return $f ? $f->type : false;
	}
	function mysql_num_rows($result) {
		if (!($result instanceof mysqli_result)) return false;
		return mysqli_num_rows($result);
	}
	function mysql_numrows($result) { return mysql_num_rows($result); }
	function mysql_num_fields($result) {
		if (!($result instanceof mysqli_result)) return false;
		return mysqli_num_fields($result);
	}
	function mysql_data_seek($result, $row_number) {
		if (!($result instanceof mysqli_result)) return false;
		return mysqli_data_seek($result, $row_number);
	}
	function mysql_free_result($result) {
		if ($result instanceof mysqli_result) { mysqli_free_result($result); return true; }
		return false;
	}
	function mysql_insert_id($link = null) {
		$l = _lmce_mysql_link($link); if (!$l) return false;
		return mysqli_insert_id($l);
	}
	function mysql_affected_rows($link = null) {
		$l = _lmce_mysql_link($link); if (!$l) return -1;
		return mysqli_affected_rows($l);
	}
	function mysql_close($link = null) {
		$l = _lmce_mysql_link($link); if (!$l) return false;
		$pool = _lmce_mysql_state('pool');
		foreach ($pool as $k => $v) { if ($v === $l) unset($pool[$k]); }
		_lmce_mysql_state('pool', $pool, true);
		if (_lmce_mysql_state('last') === $l) _lmce_mysql_state('last', null, true);
		return mysqli_close($l);
	}
	function mysql_set_charset($charset, $link = null) {
		$l = _lmce_mysql_link($link); if (!$l) return false;
		return mysqli_set_charset($l, $charset);
	}
	function mysql_list_dbs($link = null) { return mysql_query('SHOW DATABASES', $link); }
	function mysql_list_tables($database, $link = null) {
		return mysql_query('SHOW TABLES FROM `' . str_replace('`', '', $database) . '`', $link);
	}
	function mysql_tablename($result, $i) {
		if (!($result instanceof mysqli_result)) return false;
		if (!mysqli_data_seek($result, $i)) return false;
		$row = mysqli_fetch_row($result);
		return $row ? $row[0] : false;
	}
	function mysql_ping($link = null) {
		$l = _lmce_mysql_link($link); if (!$l) return false;
		return mysqli_ping($l);
	}
	function mysql_get_server_info($link = null) {
		$l = _lmce_mysql_link($link); if (!$l) return false;
		return mysqli_get_server_info($l);
	}
	function mysql_result($result, $row, $field = 0) {
		if (!($result instanceof mysqli_result)) return false;
		if (!mysqli_data_seek($result, $row)) return false;
		$r = mysqli_fetch_array($result, MYSQLI_BOTH);
		return ($r && isset($r[$field])) ? $r[$field] : false;
	}
}

/* ---------------- ereg / eregi / split emulation (POSIX regex -> PCRE) ---------------- */
if (!function_exists('ereg')) {
	function _lmce_posix_to_pcre($pattern, $case_insensitive = false) {
		$p = str_replace('~', '\\~', $pattern);
		return '~' . $p . '~' . ($case_insensitive ? 'i' : '');
	}
	function _lmce_ereg_common($pattern, $string, &$regs, $ci) {
		$string = (string)$string;
		$m = array();
		$r = @preg_match(_lmce_posix_to_pcre($pattern, $ci), $string, $m);
		if ($r === false) return false;
		if (func_num_args() >= 3) {
			if ($r === 0) { $regs = array(); return false; }
			$regs = $m;
			if (!isset($regs[0])) $regs[0] = '';
		}
		if ($r === 0) return false;
		$len = strlen($m[0]);
		return $len > 0 ? $len : 1;
	}
	function ereg($pattern, $string, &$regs = null) {
		if (func_num_args() >= 3) return _lmce_ereg_common($pattern, $string, $regs, false);
		$dummy = null;
		return _lmce_ereg_common($pattern, $string, $dummy, false);
	}
	function eregi($pattern, $string, &$regs = null) {
		if (func_num_args() >= 3) return _lmce_ereg_common($pattern, $string, $regs, true);
		$dummy = null;
		return _lmce_ereg_common($pattern, $string, $dummy, true);
	}
	function ereg_replace($pattern, $replacement, $string) {
		$r = @preg_replace(_lmce_posix_to_pcre($pattern, false), $replacement, (string)$string);
		return $r === null ? false : $r;
	}
	function eregi_replace($pattern, $replacement, $string) {
		$r = @preg_replace(_lmce_posix_to_pcre($pattern, true), $replacement, (string)$string);
		return $r === null ? false : $r;
	}
	function split($pattern, $string, $limit = -1) {
		$r = @preg_split(_lmce_posix_to_pcre($pattern, false), (string)$string, ($limit === null || $limit < 1) ? -1 : $limit);
		return $r === null ? false : $r;
	}
	function spliti($pattern, $string, $limit = -1) {
		$r = @preg_split(_lmce_posix_to_pcre($pattern, true), (string)$string, ($limit === null || $limit < 1) ? -1 : $limit);
		return $r === null ? false : $r;
	}
}

/* ---------------- PHP 8 (Ubuntu 22.04+) removals - LinuxMCE revival, OMB 2026-12-28 ---------------- */
if (!defined('E_NONE')) define('E_NONE', 0);	/* never a real PHP constant; PHP 7 read it as 0 with a notice */
if (!function_exists('get_magic_quotes_gpc'))     { function get_magic_quotes_gpc() { return false; } }
if (!function_exists('get_magic_quotes_runtime')) { function get_magic_quotes_runtime() { return false; } }
if (!function_exists('set_magic_quotes_runtime')) { function set_magic_quotes_runtime($v) { return false; } }
if (!function_exists('each')) {
	function each(&$arr) {
		$key = key($arr);
		if ($key === null) return false;
		$val = current($arr);
		next($arr);
		return array(1 => $val, 'value' => $val, 0 => $key, 'key' => $key);
	}
}
if (!function_exists('create_function')) {
	function create_function($args, $code) {
		static $n = 0;
		$name = '_lmce_lambda_' . (++$n);
		eval('function ' . $name . '(' . $args . ') {' . $code . '}');
		return $name;
	}
}
