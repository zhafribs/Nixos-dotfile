#!/usr/bin/env python3
import importlib.machinery
import importlib.util
import sys
import unittest
from pathlib import Path
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
SCRIPT = ROOT / "scripts/system/aw1000-tui"


def load_module():
    loader = importlib.machinery.SourceFileLoader("aw1000_tui", str(SCRIPT))
    spec = importlib.util.spec_from_loader("aw1000_tui", loader)
    mod = importlib.util.module_from_spec(spec)
    sys.modules["aw1000_tui"] = mod
    loader.exec_module(mod)
    return mod


m = load_module()

SA_STATUS = {
    "conn_time": "6d, 00:45:41",
    "conn_time_sec": "521141",
    "conn_time_since": "20261224132345",
    "rx": "21.4 GiB",
    "tx": "1.7 GiB",
    "modem": "Quectel RG500Q-EA",
    "mtemp": "54 &deg;C",
    "firmware": "RG500QEAAAR13A01M4G",
    "cport": "/dev/ttyUSB3",
    "protocol": "qmi",
    "csq": "28",
    "signal": "93",
    "operator_name": "UM ULTRA5G",
    "operator_mcc": "502",
    "operator_mnc": "18",
    "mode": "5G SA | n78 (3500 MHz)",
    "registration": "1",
    "cid_dec": "2594364847",
    "cid_hex": "09AA2DDAF",
    "pci": "74",
    "earfcn": "634080",
    "pband": "n78 (3500 MHz) @100 MHz",
    "s1band": "",
    "s2band": "",
    "s3band": "",
    "s4band": "",
    "rsrp": "-93",
    "rsrq": "-11",
    "rssi": "-55",
    "sinr": "11",
}

LTE_BANDS = [1, 3, 5, 7, 8, 18, 19, 20, 26, 28, 32, 34, 38, 39, 40, 41, 42, 43]
NR_BANDS = [1, 3, 5, 7, 8, 20, 28, 38, 40, 41, 77, 78, 79]
BAND_INFO = {
    "modem": "Quectel RG500Q-EA",
    "supported": [{"band": b, "txt": "TDD 3500 MHz" if b in (42, 43) else "FDD 2100 MHz"} for b in [1, 3, 5, 7, 8, 18, 19, 20, 26, 28, 32, 34, 38, 39, 40, 41, 42, 43]],
    "enabled": [1, 3, 7, 8],
    "supported5gnsa": [{"band": b, "txt": "TDD 3500 MHz" if b in (77, 78, 79) else "FDD 2100 MHz"} for b in NR_BANDS],
    "enabled5gnsa": list(NR_BANDS),
    "supported5gsa": [{"band": b, "txt": "TDD 3500 MHz" if b in (77, 78, 79) else "FDD 2100 MHz"} for b in NR_BANDS],
    "enabled5gsa": list(NR_BANDS),
}

SCAN_PAYLOAD = {
    "ok": True,
    "port": "/dev/ttyUSB3",
    "cmd": "scan",
    "output": "No QENG lines returned",
    "cainfo": [
        {
            "role": "PCC",
            "earfcn": "634080",
            "bw_raw": "12",
            "band": "NR5G BAND 78",
            "pci": "74",
        }
    ],
    "serving": [
        '+QENG: "servingcell","NOCONN","NR5G-SA","TDD", 502,18,09AA2DDAF,74,209E,634080,78,12,-93,-11,12,1,-'
    ],
    "neighbour": [],
}


class BandParsingTests(unittest.TestCase):
    def test_parse_band_label_and_labels(self):
        sa = m.parse_band_label("n78 (3500 MHz) @100 MHz")
        self.assertEqual((sa["prefix"], sa["band"], sa["freq_mhz"], sa["bw"]), ("n", 78, "3500", "100"))
        sa2 = m.parse_band_label("n78 (3500 MHz)")
        self.assertEqual(sa2["bw"], None)
        lte = m.parse_band_label("B3 (1800 MHz) @20 MHz")
        self.assertEqual((lte["prefix"], lte["band"], lte["bw"]), ("B", 3, "20"))
        self.assertEqual(m.band_label("sa", [78]), "n78")
        self.assertEqual(m.band_label("lte", [1, 3]), "B1+B3")

    def test_serving_sa_summary(self):
        sc = m.serving_cell(SA_STATUS)
        self.assertEqual(sc["family"], "sa")
        self.assertEqual(sc["tech"], "5G SA")
        self.assertEqual(sc["band"], 78)
        self.assertEqual(sc["earfcn"], 634080)
        self.assertEqual(sc["pci"], 74)
        self.assertEqual(sc["rsrp"], -93)
        self.assertEqual(sc["sinr"], 11)
        self.assertEqual(sc["prefix"], "n")
        self.assertEqual(m.active_band_summary(SA_STATUS), "5G SA | n78 @100 MHz | ARFCN 634080")
        self.assertEqual(m.cell_summary(SA_STATUS), "PCI 74 | Cell 0x09AA2DDAF")
        self.assertTrue(m.connected_predicate(SA_STATUS))
        self.assertEqual(m.parse_band_values(SA_STATUS, "sa"), {78})
        self.assertEqual(m.clean_temp("54 &deg;C"), "54 C")

    def test_active_summary_lte_and_nsa(self):
        lte = {
            "operator_name": "Digi",
            "mode": "LTE | B3 (1800 MHz)",
            "pband": "B3 (1800 MHz) @20 MHz",
            "earfcn": "1650",
            "pci": "12",
            "rsrp": "-90",
            "registration": "1",
        }
        self.assertEqual(m.serving_cell(lte)["family"], "lte")
        self.assertEqual(m.active_band_summary(lte), "LTE | B3 @20 MHz | EARFCN 1650")
        self.assertEqual(m.parse_band_values(lte, "lte"), {3})
        nsa = {
            "operator_name": "Digi",
            "mode": "5G NSA | B3 (1800 MHz)",
            "pband": "B3 (1800 MHz) @20 MHz",
            "s1band": "n78 @100 MHz",
            "earfcn": "1650",
            "pci": "12",
            "rsrp": "-90",
            "registration": "1",
        }
        self.assertEqual(m.serving_cell(nsa)["family"], "nsa")
        self.assertEqual(m.serving_cell(nsa)["band"], 78)
        self.assertEqual(m.parse_band_values(nsa, "nsa"), {78})
        self.assertEqual(m.active_band_summary(nsa), "5G NSA | B3 @20 MHz | n78 @100 MHz")

    def test_band_helpers_and_locks_summary(self):
        self.assertEqual(len(m.supported_entries(BAND_INFO, "lte")), 18)
        self.assertEqual(m.enabled_ids(BAND_INFO, "lte"), [1, 3, 7, 8])
        self.assertEqual(m.supported_ids(BAND_INFO, "sa"), NR_BANDS)
        txt = m.locks_summary(BAND_INFO, {"enabled": "0"})
        self.assertIn("LTE B1+B3+B7+B8", txt)
        self.assertIn("cell unlocked", txt)
        txt2 = m.locks_summary(
            BAND_INFO,
            {"enabled": "1", "tech": "nr", "freq": "634080", "pci": "74"},
        )
        self.assertIn("NR PCI 74 / ARFCN 634080", txt2)

    def test_parse_uci_and_cell_args(self):
        cfg = m.parse_uci(
            "\nconfig lockband\n\toption iface 'wwan'\n"
            "\toption mode_pref 'NR5G'\n\toption set_port '/dev/ttyUSB3'\n"
        )
        self.assertEqual(cfg["iface"], "wwan")
        self.assertEqual(cfg["mode_pref"], "NR5G")
        self.assertEqual(cfg["set_port"], "/dev/ttyUSB3")
        pc = m.pcilock_config_defaults(
            {"enabled": "1", "tech": "nr", "freq": "634080", "pci": "74", "scs": "30", "band": "78"}
        )
        self.assertTrue(m.has_cell_lock(pc))
        self.assertEqual(
            m.cell_lock_args(pc),
            {"tech": "nr", "freq": 634080, "pci": 74, "scs": 30, "band": 78},
        )
        self.assertFalse(m.has_cell_lock({"enabled": "0"}))
        spec = m.cell_lock_spec(
            {"family": "sa", "earfcn": 634080, "pci": 74, "band": 78, "scs_khz": 30}
        )
        self.assertEqual(spec, {"tech": "nr", "freq": 634080, "pci": 74, "scs": 30, "band": 78})

    def test_parse_qeng_sa_line(self):
        cell = m.parse_qeng_line(SCAN_PAYLOAD["serving"][0])
        self.assertEqual(cell["family"], "sa")
        self.assertEqual(cell["pci"], 74)
        self.assertEqual(cell["earfcn"], 634080)
        self.assertEqual(cell["band"], 78)
        self.assertEqual(cell["bw"], "100")
        self.assertEqual(cell["rsrp"], -93.0)
        self.assertEqual(cell["rsrq"], -11.0)
        self.assertEqual(cell["sinr"], 12.0)
        self.assertEqual(cell["scs_khz"], 30)
        cells = m.parse_scan_cells(SCAN_PAYLOAD)
        self.assertEqual(len(cells), 1)
        self.assertEqual(cells[0]["pci"], 74)
        self.assertEqual(cells[0]["band"], 78)

    def test_parse_qeng_lte_nsa_and_neighbour(self):
        lte = m.parse_qeng_line(
            '+QENG: "servingcell","NOCONN","LTE","FDD",460,01,5F1EA15,12,1650,3,5,5,DE10,-100,-12,-68,11,0,-32768,27'
        )
        self.assertEqual(lte["family"], "lte")
        self.assertEqual((lte["pci"], lte["earfcn"], lte["band"]), (12, 1650, 3))
        self.assertEqual((lte["rsrp"], lte["rsrq"], lte["sinr"]), (-100.0, -12.0, 11.0))
        nsa = m.parse_qeng_line("+QENG: \"NR5G-NSA\",460,01,747,-71,13,-11,627264,78,12,1")
        self.assertEqual(nsa["family"], "nsa")
        self.assertEqual((nsa["pci"], nsa["earfcn"], nsa["band"]), (747, 627264, 78))
        self.assertEqual((nsa["rsrp"], nsa["rsrq"], nsa["sinr"]), (-71.0, -11.0, 13.0))
        nb = m.parse_qeng_line(
            '+QENG: "neighbourcell intra","LTE",38950,276,-3,-88,-65,0,37,7,16,6,44'
        )
        self.assertEqual(nb["family"], "lte")
        self.assertEqual((nb["earfcn"], nb["pci"], nb["rsrp"], nb["rsrq"]), (38950, 276, -88.0, -3.0))
        self.assertEqual(nb["band"], 40)
        nb_nr = m.parse_qeng_line(
            '+QENG: "neighbourcell","NR5G-NSA",620000,5,-11,-88,-,-,-,-,-'
        )
        self.assertEqual(nb_nr["family"], "nsa")
        self.assertEqual((nb_nr["earfcn"], nb_nr["pci"], nb_nr["rsrp"]), (620000, 5, -88.0))


class ScoringAndStateTests(unittest.TestCase):
    def test_scoring_and_ranking(self):
        b28 = {"recv": 20, "avg_ms": 34.5, "loss_pct": 0.0}
        b1 = {"recv": 18, "avg_ms": 500.0, "loss_pct": 12.5}
        self.assertGreater(m.score_measurement(b28, 14.6, 7.3), 70.0)
        self.assertLess(m.score_measurement(b1, 1.0, 0.5), 10.0)
        self.assertTrue(m.fhd_ok(7.3))
        self.assertFalse(m.fhd_ok(4.9))
        results = {
            "n78": {"label": "n78", "available": True, "score": 77, "ping": {"avg_ms": 34, "loss_pct": 0, "recv": 8}, "download_mbps": 14, "upload_mbps": 7},
            "n3": {"label": "n3", "available": True, "score": 5, "ping": {"avg_ms": 500, "loss_pct": 0, "recv": 8}, "download_mbps": 1, "upload_mbps": 0.5},
            "n41": {"label": "n41", "available": False, "score": 0, "ping": {}, "download_mbps": 0, "upload_mbps": 0},
        }
        self.assertEqual([m.result_label(r) for r in m.rank_results(results)], ["n78", "n3", "n41"])
        self.assertEqual([m.result_label(r) for r in m.rank_results(results, "download")], ["n78", "n3", "n41"])
        self.assertEqual([m.result_label(r) for r in m.rank_results(results, "ping")], ["n78", "n3", "n41"])
        self.assertEqual(m.best_metric_text(results["n78"], "ping"), "ping 34.0 ms / loss 0%")

    def test_adaptive_download_stages(self):
        calls = []
        speeds = {5_000_000: 20.0, 20_000_000: 60.0, 60_000_000: 60.0}

        def fake_download(nbytes, timeout=15):
            calls.append(nbytes)
            return {"bytes": nbytes, "time_s": 4.0, "mbps": speeds.get(nbytes, 60.0), "exit": 0, "http": 200}

        with patch.object(m, "measure_download", fake_download):
            res = m.adaptive_download(5_000_000, 100_000_000, fast_mbps=8.0, target_seconds=8.0)
        self.assertEqual(calls, [5_000_000, 20_000_000, 60_000_000])
        self.assertEqual(res["requested_bytes"], 60_000_000)

    def test_update_neighbors_merges_serving_and_scan(self):
        state = m.AppState()
        m.update_neighbors(state, status=SA_STATUS)
        key = ("sa", 634080, 74)
        self.assertIn(key, state.neighbors)
        self.assertTrue(state.neighbors[key]["serving"])
        scan_cells = [
            {"family": "sa", "tech": "NR5G-SA", "pci": 74, "earfcn": 634080, "band": 78, "rsrp": -94, "rsrq": -12, "sinr": 10, "scs_khz": 30},
            {"family": "lte", "tech": "LTE", "pci": 12, "earfcn": 1650, "band": 3, "rsrp": -90, "rsrq": -10, "sinr": 8},
        ]
        m.update_neighbors(state, status=SA_STATUS, scan_cells=scan_cells, count_seen=True)
        self.assertTrue(state.neighbors[key]["serving"])
        self.assertEqual(state.neighbors[key]["seen"], 2)
        self.assertFalse(state.neighbors[("lte", 1650, 12)]["serving"])
        cells = m.sorted_neighbors(state)
        self.assertTrue(cells[0]["serving"])
        self.assertEqual(cells[1]["family"], "lte")
        self.assertEqual(m.cell_lock_spec(cells[1])["tech"], "lte")
        self.assertEqual(m.default_family_from_state(state), "sa")


class FakeHttpClient(m.RouterClient):
    def __init__(self, password="secret"):
        super().__init__("fake", password)
        self.calls = []
        self.login_codes = [0]
        self.exec_results = {}

    def _rpc_http(self, obj, method, params, timeout=8.0, session_id=None):
        self.calls.append((obj, method, params))
        if obj == "session" and method == "login":
            code = self.login_codes.pop(0) if self.login_codes else 0
            if code == 0:
                return 0, {"ubus_rpc_session": "session123"}
            return code, None
        if obj == "file" and method == "exec":
            cmd = params.get("command")
            return 0, self.exec_results.get(cmd, {"code": 0, "stdout": "{}", "stderr": ""})
        if obj == "network.interface" and method == "dump":
            return 0, {"interface": [{"interface": "wwan_4", "l3_device": "wwan0_1", "ipv4-address": [{"address": "21.252.52.20"}]}]}
        return 0, {}


class ClientProtocolTests(unittest.TestCase):
    def test_login_and_auth_error(self):
        c = FakeHttpClient()
        c.login()
        self.assertTrue(c.logged_in)
        self.assertEqual(c.session_id, "session123")
        obj, method, params = c.calls[-1]
        self.assertEqual((obj, method), ("session", "login"))
        self.assertEqual(params, {"username": "root", "password": "secret"})
        bad = FakeHttpClient()
        bad.login_codes = [6]
        with self.assertRaises(m.RouterAuthError):
            bad.login()

    def test_exec_and_status(self):
        c = FakeHttpClient()
        c.exec_results["/usr/share/3ginfo-lite/3ginfo.sh"] = {
            "code": 0,
            "stdout": json_dumps(SA_STATUS),
            "stderr": "",
        }
        st = c.get_status()
        self.assertEqual(st["operator_name"], "UM ULTRA5G")
        self.assertEqual(c.get_wan_ip(), "21.252.52.20")
        c.exec_results["/usr/bin/lockband.sh"] = {
            "code": 0,
            "stdout": json_dumps(BAND_INFO),
            "stderr": "",
        }
        info = c.get_band_info()
        self.assertEqual(m.enabled_ids(info, "lte"), [1, 3, 7, 8])
        info2 = c.get_band_info()
        self.assertIs(info, info2)
        info3 = c.get_band_info(force=True)
        self.assertTrue(info3 is not info)

    def test_uci_config_read(self):
        class UciClient(m.RouterClient):
            def __init__(self):
                super().__init__("fake", "pw")
                self.logged_in = True
                self.session_id = "s"

            def _rpc_http(self, obj, method, params, timeout=8.0, session_id=None):
                if obj == "uci" and method == "get":
                    if params["config"] == "lockband":
                        return 0, {
                            "values": {
                                "cfg01": {
                                    ".type": "lockband",
                                    "iface": "wwan",
                                    "mode_pref": "NR5G",
                                    "set_port": "/dev/ttyUSB3",
                                }
                            }
                        }
                    if params["config"] == "pcilock":
                        return 0, {
                            "values": {
                                "cfg": {
                                    ".type": "pcilock",
                                    "enabled": "1",
                                    "tech": "nr",
                                    "freq": "634080",
                                    "pci": "74",
                                    "scs": "30",
                                    "band": "78",
                                }
                            }
                        }
                raise AssertionError((obj, method, params))

        c = UciClient()
        lb = c.get_lockband_config()
        self.assertEqual(lb["mode_pref"], "NR5G")
        self.assertEqual(lb["set_port"], "/dev/ttyUSB3")
        pc = c.get_pcilock_config()
        self.assertTrue(m.has_cell_lock(pc))

    def test_band_and_mode_commands(self):
        class CmdClient(m.RouterClient):
            def __init__(self):
                super().__init__("fake", "pw")
                self.exec_calls = []
                self.logged_in = True
                self.session_id = "s"

            def exec(self, command, params=None, timeout=15.0):
                self.exec_calls.append((command, list(params or [])))
                return "OK"

        c = CmdClient()
        c.set_bands("sa", [78])
        self.assertEqual(
            c.exec_calls[-1],
            ("/usr/bin/lockband.sh", ["setbands5gsa", "78"]),
        )
        c.set_mode_pref("LTE", {"set_port": "/dev/ttyUSB3", "iface": "wwan", "wanrestart": "1", "modemrestart": "0", "restartcmd": "AT+CFUN=1,1", "usbnet": "0"})
        self.assertEqual(
            c.exec_calls[-2],
            ("/usr/bin/sms_tool", ["-d", "/dev/ttyUSB3", "at", 'AT+QNWPREFCFG="mode_pref",LTE']),
        )
        self.assertEqual(
            c.exec_calls[-1][0],
            "/usr/bin/lockband-uci-save.sh",
        )
        self.assertEqual(c.exec_calls[-1][1][5], "LTE")

    def test_cell_commands(self):
        class CmdClient(m.RouterClient):
            def __init__(self):
                super().__init__("fake", "pw")
                self.exec_calls = []
                self.logged_in = True
                self.session_id = "s"

            def exec(self, command, params=None, timeout=15.0):
                self.exec_calls.append((command, list(params or [])))
                return json_dumps({"ok": True, "cmd": "lock"})

        c = CmdClient()
        c.cell_lock("nr", 634080, 74, scs=30, band=78)
        self.assertEqual(
            c.exec_calls[-1],
            ("/usr/share/3ginfo-lite/cellctl.sh", ["lock", "nr", "634080", "74", "30", "78"]),
        )
        c.cell_unlock()
        self.assertEqual(c.exec_calls[-1], ("/usr/share/3ginfo-lite/cellctl.sh", ["unlock"]))


def json_dumps(obj):
    import json

    return json.dumps(obj)


class FakeBandClient:
    def __init__(self, mode="NR5G", sa_enabled=None):
        self.mode = mode
        self.sa_enabled = list(sa_enabled if sa_enabled is not None else NR_BANDS)
        self.lte_enabled = [1, 3, 7, 8]
        self.nsa_enabled = list(NR_BANDS)
        self.calls = []

    def get_status(self, timeout=15.0):
        if self.mode == "LTE":
            if not self.lte_enabled:
                return dict(SA_STATUS, registration="0", mode="-", pband="", operator_name="-")
            band = self.lte_enabled[0]
            data = dict(
                SA_STATUS,
                operator_name="Digi",
                mode=f"LTE | B{band} (1800 MHz)",
                pband=f"B{band} (1800 MHz) @20 MHz",
                earfcn="1650",
                pci="12",
                rsrp="-90",
                rsrq="-10",
                sinr="15",
            )
            return data
        if not self.sa_enabled:
            return dict(SA_STATUS, registration="0", mode="-", pband="", operator_name="-")
        band = 78 if 78 in self.sa_enabled else self.sa_enabled[0]
        if band == 78:
            data = dict(
                SA_STATUS,
                mode="5G SA | n78 (3500 MHz)",
                pband="n78 (3500 MHz) @100 MHz",
                earfcn="634080",
                pci="74",
            )
        else:
            data = dict(
                SA_STATUS,
                mode=f"5G SA | n{band} (1800 MHz)",
                pband=f"n{band} (1800 MHz) @20 MHz",
                earfcn="361000",
                pci="100",
            )
        return data

    def get_band_info(self, force=False, max_age=10.0):
        info = dict(BAND_INFO)
        info["enabled"] = list(self.lte_enabled)
        info["enabled5gnsa"] = list(self.nsa_enabled)
        info["enabled5gsa"] = list(self.sa_enabled)
        return info

    def set_bands(self, family, band_ids):
        self.calls.append(("set_bands", family, list(band_ids)))
        if family == "sa":
            self.sa_enabled = list(band_ids)
        elif family == "nsa":
            self.nsa_enabled = list(band_ids)
        else:
            self.lte_enabled = list(band_ids)

    def get_lockband_config(self):
        return m.lockband_config_defaults(
            {"mode_pref": self.mode, "iface": "wwan", "set_port": "/dev/ttyUSB3"}
        )

    def get_pcilock_config(self):
        return {"enabled": "0", "persist": "1", "port": "/dev/ttyUSB3"}

    def restart_wan(self, cfg=None):
        self.calls.append(("restart_wan",))


class BandTaskTests(unittest.TestCase):
    def setup_fakes(self, fake):
        def fake_ping(*args, **kwargs):
            active = fake.get_status()
            band = m.serving_cell(active)["band"]
            ms = 30.0 if band == 3 else 200.0
            return {"sent": 8, "recv": 8, "loss_pct": 0.0, "avg_ms": ms}

        def fake_down(*args, **kwargs):
            band = m.serving_cell(fake.get_status())["band"]
            return {"exit": 0, "mbps": 50.0 if band == 3 else 5.0, "bytes": 1, "time_s": 0.1, "http": 200}

        def fake_up(*args, **kwargs):
            band = m.serving_cell(fake.get_status())["band"]
            return {"exit": 0, "mbps": 20.0 if band == 3 else 2.0, "bytes": 1, "time_s": 0.1, "http": 200}

        return (
            patch.object(m, "measure_ping", fake_ping),
            patch.object(m, "measure_download", fake_down),
            patch.object(m, "measure_upload", fake_up),
            patch.object(m, "wait_for_internet", lambda *a, **k: True),
        )

    def test_preset_selects_best_band(self):
        fake = FakeBandClient(sa_enabled=[78, 3])
        patchers = self.setup_fakes(fake)
        events = []
        with patchers[0], patchers[1], patchers[2], patchers[3]:
            m.task_band_scan(
                fake,
                lambda k, e, d=None: events.append((k, e, d)),
                "sa",
                "singles",
                [78, 3],
                preset="ping",
            )
        done = [d for k, e, d in events if k == "bands" and e == "done"][-1]
        results = [d for k, e, d in events if k == "bands" and e == "result"]
        self.assertTrue(done["ok"], done)
        self.assertEqual(done["preset"], "ping")
        self.assertEqual(fake.sa_enabled, [3])
        self.assertIn("applied n3", done["message"])
        self.assertEqual(len(results), 2)

    def test_band_test_restores_previous_config(self):
        fake = FakeBandClient(sa_enabled=[78])
        patchers = self.setup_fakes(fake)
        events = []
        with patchers[0], patchers[1], patchers[2], patchers[3]:
            m.task_band_scan(
                fake,
                lambda k, e, d=None: events.append((k, e, d)),
                "sa",
                "singles",
                [3],
            )
        done = [d for k, e, d in events if k == "bands" and e == "done"][-1]
        self.assertTrue(done["ok"], done)
        self.assertEqual(fake.sa_enabled, [78])
        self.assertIn("previous config restored", done["message"])

    def test_apply_bands_rolls_back_on_failure(self):
        fake = FakeBandClient(sa_enabled=[78])
        events = []

        def fake_wait(client, family, ids, progress=None, timeout=35.0):
            if set(ids) == {3}:
                return False, client.get_status()
            return True, client.get_status()

        with patch.object(m, "wait_for_bands", fake_wait), patch.object(
            m, "wait_for_internet", lambda *a, **k: True
        ):
            m.task_apply_bands(
                fake,
                lambda k, e, d=None: events.append((k, e, d)),
                "sa",
                [3],
            )
        done = [d for k, e, d in events if k == "bands" and e == "done"][-1]
        self.assertFalse(done["ok"])
        self.assertIn("previous config restored", done["message"])
        self.assertEqual(fake.sa_enabled, [78])

    def test_apply_bands_success(self):
        fake = FakeBandClient(sa_enabled=list(NR_BANDS))
        events = []
        with patch.object(m, "wait_for_internet", lambda *a, **k: True):
            m.task_apply_bands(
                fake,
                lambda k, e, d=None: events.append((k, e, d)),
                "sa",
                [78],
            )
        done = [d for k, e, d in events if k == "bands" and e == "done"][-1]
        self.assertTrue(done["ok"], done)
        self.assertEqual(fake.sa_enabled, [78])
        self.assertIn("band_info", done)


class ModeAndCellTaskTests(unittest.TestCase):
    def test_network_mode_switch_and_rollback(self):
        class FakeModeClient:
            def __init__(self):
                self.mode = "NR5G"
                self.calls = []
                self.fail_to = None

            def get_lockband_config(self):
                return m.lockband_config_defaults({"mode_pref": self.mode})

            def set_mode_pref(self, mode, cfg=None):
                self.calls.append(("set_mode", mode))
                if mode == self.fail_to:
                    raise m.RouterError("bad mode")
                self.mode = mode
                return "OK"

            def restart_wan(self, cfg=None):
                self.calls.append(("restart_wan",))

            def get_status(self, timeout=15.0):
                if self.mode == "LTE":
                    return dict(SA_STATUS, mode="LTE | B3 (1800 MHz)", pband="B3 (1800 MHz) @20 MHz", operator_name="Digi")
                return dict(SA_STATUS)

        events = []
        with patch.object(m, "wait_for_internet", lambda *a, **k: True):
            fake = FakeModeClient()
            m.task_apply_network_mode(fake, lambda k, e, d=None: events.append((k, e, d)), "LTE")
            done = [d for k, e, d in events if k == "mode" and e == "done"][-1]
            self.assertTrue(done["ok"], done)
            self.assertEqual(fake.mode, "LTE")
            # Failure while trying to restore old mode after switching to LTE only
            events2 = []
            fake2 = FakeModeClient()
            fake2.mode = "LTE"
            orig_set = fake2.set_mode_pref

            def fail_a_auto(mode, cfg=None):
                if mode == "AUTO":
                    fake2.calls.append(("set_mode", mode))
                    raise m.RouterError("rejected")
                return orig_set(mode, cfg)

            fake2.set_mode_pref = fail_a_auto
            m.task_apply_network_mode(fake2, lambda k, e, d=None: events2.append((k, e, d)), "AUTO")
            done2 = [d for k, e, d in events2 if k == "mode" and e == "done"][-1]
            self.assertFalse(done2["ok"])
            self.assertIn("previous mode restored", done2["message"])
            self.assertEqual(fake2.mode, "LTE")

    def test_cell_apply_and_rollback(self):
        class FakeCellClient:
            def __init__(self, locked=False):
                self.cfg = (
                    {"enabled": "1", "tech": "nr", "freq": "634080", "pci": "74", "scs": "30", "band": "78", "persist": "1", "port": "/dev/ttyUSB3"}
                    if locked
                    else {"enabled": "0", "persist": "1", "port": "/dev/ttyUSB3"}
                )
                self.active = {"pci": 74, "earfcn": 634080} if locked else {"pci": 74, "earfcn": 634080}
                self.calls = []
                self.fail_lock = None

            def get_pcilock_config(self):
                return dict(self.cfg)

            def cell_lock(self, tech=None, freq=None, pci=None, scs=None, band=None):
                self.calls.append(("lock", tech, freq, pci, scs, band))
                if self.fail_lock == pci:
                    raise m.RouterError("lock rejected")
                self.cfg = {"enabled": "1", "tech": tech, "freq": str(freq), "pci": str(pci), "scs": str(scs or ""), "band": str(band or ""), "persist": "1", "port": "/dev/ttyUSB3"}
                self.active = {"pci": pci, "earfcn": freq}

            def cell_unlock(self):
                self.calls.append(("unlock",))
                self.cfg = {"enabled": "0", "persist": "1", "port": "/dev/ttyUSB3"}

            def get_lockband_config(self):
                return m.lockband_config_defaults({"mode_pref": "NR5G"})

            def set_mode_pref(self, mode, cfg=None):
                self.calls.append(("set_mode", mode))

            def restart_wan(self, cfg=None):
                self.calls.append(("restart_wan",))

            def get_status(self, timeout=15.0):
                if not self.active:
                    return dict(SA_STATUS, registration="0", mode="-", pband="")
                return dict(
                    SA_STATUS,
                    pci=str(self.active["pci"]),
                    earfcn=str(self.active["earfcn"]),
                    mode="5G SA | n78 (3500 MHz)",
                    pband="n78 (3500 MHz) @100 MHz",
                )

        events = []
        with patch.object(m, "wait_for_internet", lambda *a, **k: True):
            fake = FakeCellClient(locked=False)
            cell = {"family": "sa", "pci": 74, "earfcn": 634080, "band": 78, "scs_khz": 30}
            fake.active = {"pci": 999, "earfcn": 111}
            m.task_apply_cell(fake, lambda k, e, d=None: events.append((k, e, d)), cell)
            done = [d for k, e, d in events if k == "cells" and e == "done"][-1]
            self.assertTrue(done["ok"], done)
            self.assertEqual(fake.cfg["enabled"], "1")
            self.assertEqual(fake.cfg["pci"], "74")
            # Failure rolls back to the previous locked cell
            events2 = []
            fake2 = FakeCellClient(locked=True)
            fake2.active = {"pci": 74, "earfcn": 634080}
            fake2.fail_lock = 555
            cell2 = {"family": "sa", "pci": 555, "earfcn": 634080, "band": 78, "scs_khz": 30}
            m.task_apply_cell(fake2, lambda k, e, d=None: events2.append((k, e, d)), cell2)
            done2 = [d for k, e, d in events2 if k == "cells" and e == "done"][-1]
            self.assertFalse(done2["ok"])
            self.assertIn("previous config restored", done2["message"])
            self.assertEqual(fake2.cfg["pci"], "74")

    def test_cell_test_restores_unlocked_state(self):
        class FakeTestCell:
            def __init__(self):
                self.cfg = {"enabled": "0", "persist": "1", "port": "/dev/ttyUSB3"}
                self.active = {"pci": 74, "earfcn": 634080}
                self.calls = []

            def get_pcilock_config(self):
                return dict(self.cfg)

            def get_status(self, timeout=15.0):
                return dict(
                    SA_STATUS,
                    pci=str(self.active["pci"]),
                    earfcn=str(self.active["earfcn"]),
                )

            def cell_lock(self, tech=None, freq=None, pci=None, scs=None, band=None):
                self.calls.append(("lock", pci, freq))
                self.active = {"pci": pci, "earfcn": freq}
                self.cfg = {"enabled": "1", "tech": tech, "freq": str(freq), "pci": str(pci), "scs": str(scs), "band": str(band), "persist": "1", "port": "/dev/ttyUSB3"}

            def cell_unlock(self):
                self.calls.append(("unlock",))
                self.cfg = {"enabled": "0", "persist": "1", "port": "/dev/ttyUSB3"}
                self.active = {"pci": 74, "earfcn": 634080}

            def get_lockband_config(self):
                return m.lockband_config_defaults({"mode_pref": "NR5G"})

            def set_mode_pref(self, mode, cfg=None):
                self.calls.append(("set_mode", mode))

            def restart_wan(self, cfg=None):
                self.calls.append(("restart_wan",))

        events = []
        with patch.object(m, "wait_for_internet", lambda *a, **k: True), patch.object(
            m, "measure_ping", lambda *a, **k: {"recv": 10, "avg_ms": 35.0, "loss_pct": 0.0}
        ), patch.object(
            m, "measure_download", lambda *a, **k: {"mbps": 20.0, "exit": 0}
        ), patch.object(
            m, "measure_upload", lambda *a, **k: {"mbps": 8.0, "exit": 0}
        ):
            fake = FakeTestCell()
            cell = {"family": "sa", "pci": 999, "earfcn": 634080, "band": 78, "scs_khz": 30}
            m.task_test_cell(fake, lambda k, e, d=None: events.append((k, e, d)), cell)
        done = [d for k, e, d in events if k == "cells" and e == "done"][-1]
        self.assertTrue(done["ok"], done)
        self.assertIn("previous config restored", done["message"])
        self.assertEqual(fake.cfg["enabled"], "0")
        self.assertIn(("unlock",), fake.calls)


if __name__ == "__main__":
    unittest.main()
