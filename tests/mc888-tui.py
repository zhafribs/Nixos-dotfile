#!/usr/bin/env python3
import importlib.machinery
import importlib.util
import sys
import unittest
from pathlib import Path
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
SCRIPT = ROOT / "scripts/system/mc888-tui"


def load_module():
    loader = importlib.machinery.SourceFileLoader("mc888_tui", str(SCRIPT))
    spec = importlib.util.spec_from_loader("mc888_tui", loader)
    mod = importlib.util.module_from_spec(spec)
    sys.modules["mc888_tui"] = mod
    loader.exec_module(mod)
    return mod


m = load_module()


class BandParsingTests(unittest.TestCase):
    def test_earfcn_to_lte_band(self):
        cases = {
            "500": 1,
            "1848": 3,
            "1650": 3,
            "3150": 7,
            "3348": 7,
            "3600": 8,
            "9310": 28,
            "0": 1,
            "599": 1,
            "99999": None,
            "": None,
        }
        for earfcn, expected in cases.items():
            self.assertEqual(m.band_for_earfcn(earfcn), expected, earfcn)

    def test_band_masks_roundtrip(self):
        self.assertEqual(m.mask_for_bands([1, 3]), 0x5)
        self.assertEqual(m.mask_for_bands([28]), 0x8000000)
        self.assertEqual(m.mask_for_earfcn(9310), 0x8000000)
        self.assertEqual(m.mask_for_earfcn(99999), m.ALL_LTE_MASK)
        self.assertEqual(m.parse_mask("0x008000000"), 0x8000000)
        self.assertEqual(m.parse_mask(""), None)
        self.assertEqual(m.lock_bands_text("0x008000000"), "B28")
        self.assertEqual(m.lock_bands_text("0x5"), "B1+B3")
        self.assertIn("B1", m.lock_bands_text("0x100000001"))

    def test_parse_neighbors_uses_decimal_pci(self):
        raw = "9310,428,-14,-104,-70;9310,398,-17,-107,-82;500,1,-12,-95,-64;"
        cells = m.parse_neighbors(raw)
        self.assertEqual(len(cells), 3)
        self.assertEqual(cells[0]["earfcn"], 9310)
        self.assertEqual(cells[0]["pci"], 428)
        self.assertEqual(cells[0]["band"], 28)
        self.assertEqual(cells[0]["rsrp"], -104.0)
        self.assertEqual(cells[0]["rsrq"], -14.0)
        self.assertEqual(cells[1]["pci"], 398)
        self.assertEqual(cells[2]["band"], 1)
        self.assertEqual(m.parse_neighbors(""), [])

    def test_parse_scells_and_signal(self):
        st = {
            "lte_multi_ca_scell_info": "1,1,1,3,1848,20.0;2,1,2,3,1650,20.0;",
            "lte_multi_ca_scell_sig_info": "-96.7,-11.0,12.1,-76.8,1,1;-97.6,-14.2,14.7,-74.4,0,1;",
        }
        cells = m.parse_scells(st)
        self.assertEqual(len(cells), 2)
        self.assertEqual(cells[0]["band"], 3)
        self.assertEqual(cells[0]["earfcn"], 1848)
        self.assertEqual(cells[0]["bandwidth"], "20.0")
        self.assertEqual(cells[0]["rsrp"], -96.7)
        self.assertEqual(cells[1]["earfcn"], 1650)
        self.assertEqual(cells[1]["sinr"], 14.7)

    def test_parse_nr_ignores_stale_fields(self):
        stale = {
            "nr5g_action_band": "",
            "nr5g_action_nsa_band": "-1",
            "nr5g_action_channel": "-1",
            "nr5g_pci": "f9",
            "Z5g_rsrp": "",
        }
        self.assertIsNone(m.parse_nr(stale))
        active = dict(stale, nr5g_action_band="78", nr5g_action_channel="633984", nr5g_pci="1a", Z5g_rsrp="-88")
        nr = m.parse_nr(active)
        self.assertEqual(nr["band"], "78")
        self.assertEqual(nr["channel"], "633984")
        self.assertEqual(nr["pci"], 26)
        self.assertEqual(nr["rsrp"], -88.0)

    def test_serving_cell_hex_pci_and_enodeb(self):
        st = {
            "network_type": "LTE-NSA",
            "wan_active_band": "LTE BAND 28",
            "wan_active_channel": "9310",
            "lte_pci": "1ac",
            "cell_id": "ac9811e",
            "lte_rsrp": "-105",
            "lte_rsrq": "-15",
            "lte_snr": "4.6",
            "lte_rssi": "-70",
            "bandwidth": "20MHz",
            "tx_power": "17",
        }
        sc = m.serving_cell(st)
        self.assertEqual(sc.band, 28)
        self.assertEqual(sc.earfcn, 9310)
        self.assertEqual(sc.pci, 428)
        self.assertEqual(sc.cell_id, int("ac9811e", 16))
        self.assertEqual(sc.enodeb, int("ac9811e", 16) >> 8)
        self.assertEqual(sc.bandwidth, "20")
        self.assertEqual(sc.tx_power, "17")

    def test_active_summary_b28_clean(self):
        st = {
            "network_type": "LTE-NSA",
            "wan_active_band": "LTE BAND 28",
            "wan_active_channel": "9310",
            "lte_pci": "1ac",
            "cell_id": "ac9811e",
            "bandwidth": "20MHz",
            "lte_band_lock": "0x008000000",
            "pci_lock": "",
            "wan_lte_ca": "ca_deconfigured",
            "lte_multi_ca_scell_info": "",
            "nr5g_action_band": "",
            "nr5g_action_nsa_band": "-1",
            "nr5g_action_channel": "-1",
            "nr5g_pci": "f9",
        }
        txt = m.active_bands_summary(st)
        self.assertEqual(txt, "LTE B28 EARFCN 9310 20MHz")
        self.assertEqual(m.locks_summary(st), "band B28 | cell unlocked")

    def test_active_summary_ca_and_lock(self):
        st = {
            "wan_active_band": "LTE BAND 3",
            "wan_active_channel": "1848",
            "lte_pci": "1",
            "wan_lte_ca": "ca_activated",
            "lte_multi_ca_scell_info": "1,1,1,3,1650,20.0;2,1,1,7,3150,20.0;",
            "lte_multi_ca_scell_sig_info": "",
            "lte_band_lock": "0x000000005",
            "lte_pci_lock": "138",
            "lte_earfcn_lock": "1848",
        }
        txt = m.active_bands_summary(st)
        self.assertIn("CA active", txt)
        self.assertIn("+ B3@1650 20.0MHz", txt)
        self.assertIn("+ B7@3150 20.0MHz", txt)
        self.assertEqual(m.locks_summary(st), "band B1+B3 | cell PCI 138 / EARFCN 1848")
        st2 = dict(st, lte_pci_lock="1", lte_earfcn_lock="1")
        self.assertEqual(m.locks_summary(st2), "band B1+B3 | cell unlocked")


class ScoringAndStateTests(unittest.TestCase):
    def test_scoring_prefers_low_ping_and_marks_fhd(self):
        b28 = {"recv": 20, "avg_ms": 34.5, "loss_pct": 0.0}
        b1 = {"recv": 18, "avg_ms": 500.0, "loss_pct": 12.5}
        good = m.score_measurement(b28, 14.6, 7.3)
        bad = m.score_measurement(b1, 1.0, 0.5)
        self.assertGreater(good, 70.0)
        self.assertLess(bad, 10.0)
        self.assertTrue(m.fhd_ok(7.3))
        self.assertFalse(m.fhd_ok(4.9))
        self.assertEqual(m.score_measurement({"recv": 0, "loss_pct": 100}, 0, 0), 0.0)

    def test_rank_results(self):
        results = {
            "B1": {"label": "B1", "score": 3.5, "ping": {"avg_ms": 500}, "download_mbps": 1, "upload_mbps": 0.5},
            "B28": {"label": "B28", "score": 77.2, "ping": {"avg_ms": 34}, "download_mbps": 14, "upload_mbps": 7},
        }
        ranked = m.rank_results(results)
        self.assertEqual([m.result_label(r) for r in ranked], ["B28", "B1"])

    def test_preset_rankings(self):
        results = {
            "fast_ping": {
                "label": "B28",
                "available": True,
                "score": 60.0,
                "ping": {"avg_ms": 30.0, "loss_pct": 0.0, "recv": 8},
                "download_mbps": 5.0,
                "upload_mbps": 2.0,
            },
            "fast_download": {
                "label": "B7",
                "available": True,
                "score": 70.0,
                "ping": {"avg_ms": 200.0, "loss_pct": 0.0, "recv": 8},
                "download_mbps": 50.0,
                "upload_mbps": 10.0,
            },
            "fast_upload": {
                "label": "B3",
                "available": True,
                "score": 65.0,
                "ping": {"avg_ms": 80.0, "loss_pct": 0.0, "recv": 8},
                "download_mbps": 10.0,
                "upload_mbps": 20.0,
            },
            "unavailable": {
                "label": "B5",
                "available": False,
                "score": 0.0,
                "ping": {},
                "download_mbps": 0.0,
                "upload_mbps": 0.0,
            },
        }
        expected = {
            "ping": ["B28", "B3", "B7", "B5"],
            "download": ["B7", "B3", "B28", "B5"],
            "streaming": ["B3", "B7", "B28", "B5"],
            "balanced": ["B7", "B3", "B28", "B5"],
        }
        for mode, order in expected.items():
            ranked = m.rank_results(results, mode)
            self.assertEqual([m.result_label(r) for r in ranked], order, mode)
        self.assertEqual(m.best_metric_text(results["fast_ping"], "ping"), "ping 30.0 ms / loss 0%")
        self.assertEqual(m.best_metric_text(results["fast_download"], "download"), "down 50.00 Mbps")
        self.assertEqual(m.best_metric_text(results["fast_upload"], "streaming"), "up 20.00 Mbps")

    def test_ping_preset_prefers_loss_penalty(self):
        clean = {"available": True, "score": 50, "ping": {"avg_ms": 60, "loss_pct": 0, "recv": 8}, "download_mbps": 5, "upload_mbps": 2}
        lossy = {"available": True, "score": 60, "ping": {"avg_ms": 40, "loss_pct": 10, "recv": 7}, "download_mbps": 50, "upload_mbps": 10}
        self.assertEqual(m.rank_results({"clean": clean, "lossy": lossy}, "ping")[0]["ping"]["loss_pct"], 0)

    def test_adaptive_download_escalates_and_caps(self):
        calls = []
        speeds = {5_000_000: 20.0, 20_000_000: 60.0, 60_000_000: 60.0}

        def fake_download(nbytes, timeout=15):
            calls.append(nbytes)
            return {
                "bytes": nbytes,
                "time_s": 4.0,
                "mbps": speeds.get(nbytes, 60.0),
                "exit": 0,
                "http": 200,
            }

        with patch.object(m, "measure_download", fake_download):
            res = m.adaptive_download(
                5_000_000, 100_000_000, fast_mbps=8.0, target_seconds=8.0
            )
        self.assertEqual(calls, [5_000_000, 20_000_000, 60_000_000])
        self.assertEqual(res["requested_bytes"], 60_000_000)
        self.assertEqual(res["mbps"], 60.0)
        self.assertEqual(len(res["stages"]), 3)

        calls.clear()

        def very_fast_download(nbytes, timeout=15):
            calls.append(nbytes)
            return {"bytes": nbytes, "time_s": 1.0, "mbps": 200.0, "exit": 0, "http": 200}

        with patch.object(m, "measure_download", very_fast_download):
            res = m.adaptive_download(
                5_000_000, 100_000_000, fast_mbps=8.0, target_seconds=8.0
            )
        self.assertEqual(calls, [5_000_000, 100_000_000])
        self.assertEqual(res["requested_bytes"], 100_000_000)

        calls.clear()

        def slow_download(nbytes, timeout=15):
            calls.append(nbytes)
            return {"bytes": nbytes, "time_s": 10.0, "mbps": 4.0, "exit": 0, "http": 200}

        with patch.object(m, "measure_download", slow_download):
            res = m.adaptive_download(5_000_000, 100_000_000)
        self.assertEqual(calls, [5_000_000])
        self.assertEqual(res["requested_bytes"], 5_000_000)
        self.assertEqual(len(res["stages"]), 1)

    def test_sparkline_and_fmt(self):
        self.assertEqual(m.fmt_num(None, " ms"), "--")
        self.assertEqual(m.fmt_num(34.56, " ms", 1), "34.6 ms")
        self.assertEqual(m.sparkline([]), "no samples yet")
        line = m.sparkline([1, 2, 3, 4, 10], width=5)
        self.assertEqual(len(line), 5)
        self.assertEqual(line[-1], "@")

    def test_update_neighbors_marks_serving_and_merges(self):
        state = m.AppState()
        st1 = {
            "network_type": "LTE",
            "wan_active_band": "LTE BAND 28",
            "wan_active_channel": "9310",
            "lte_pci": "1ac",
            "cell_id": "ac9811e",
            "lte_rsrp": "-105",
            "lte_rsrq": "-15",
            "lte_rssi": "-70",
            "ngbr_cell_info": "9310,428,-14,-104,-70;9310,398,-17,-107,-82;500,1,-12,-95,-64",
        }
        m.update_neighbors(state, st1)
        self.assertEqual(len(state.neighbors), 3)
        cells = m.sorted_neighbors(state)
        self.assertTrue(cells[0]["serving"])
        self.assertEqual(cells[0]["pci"], 428)
        self.assertEqual(cells[0]["cell_id"], int("ac9811e", 16))
        self.assertEqual(cells[0]["enodeb"], int("ac9811e", 16) >> 8)
        # A second poll without the serving cell in neighbor list keeps it merged.
        st2 = dict(st1, ngbr_cell_info="9310,398,-18,-106,-82")
        m.update_neighbors(state, st2)
        self.assertEqual(state.neighbors[(9310, 428)]["serving"], True)
        self.assertEqual(state.neighbors[(9310, 398)]["seen"], 2)

    def test_snapshot_cell_lock_detection(self):
        self.assertFalse(m.snapshot_has_cell_lock({"cell_pci": "", "cell_earfcn": ""}))
        self.assertFalse(m.snapshot_has_cell_lock({"cell_pci": "1", "cell_earfcn": "1"}))
        self.assertTrue(m.snapshot_has_cell_lock({"cell_pci": "138", "cell_earfcn": "500"}))
        self.assertTrue(m.snapshot_has_cell_lock({"cell_pci": "1", "cell_earfcn": "500"}))


class FakeRouter(m.RouterClient):
    def __init__(self, password="secret"):
        super().__init__("fake", password)
        self.calls = []

    def raw_get(self, cmds, timeout=6.0):
        if isinstance(cmds, (list, tuple)):
            cmd = ",".join(cmds)
        else:
            cmd = str(cmds)
        self.calls.append(("GET", cmd, None))
        if cmd == "LD":
            return {"LD": "L" * 64}
        if cmd == "RD":
            return {"RD": "RDTOKEN"}
        if "wa_inner_version" in cmd:
            return {"Language": "en", "cr_version": "CRV", "wa_inner_version": "INNER"}
        return {}

    def _json_request(self, method, path, params=None, timeout=6.0):
        self.calls.append((method, path, params))
        if params and params.get("goformId") == "LOGIN":
            return {"result": "0"}
        if params and params.get("goformId") == "DEVELOPER_OPTION_LOGIN":
            return {"result": "0"}
        return {}


class ClientProtocolTests(unittest.TestCase):
    def test_login_hash_and_developer_session(self):
        c = FakeRouter()
        c.login()
        self.assertTrue(c.logged_in)
        self.assertTrue(c.dev_logged_in)
        login_call = next(
            p for _, _, p in c.calls if p and p.get("goformId") == "LOGIN"
        )
        expected = m.sha256_upper(m.sha256_upper("secret") + "L" * 64)
        self.assertEqual(login_call["password"], expected)
        dev_call = next(
            p for _, _, p in c.calls if p and p.get("goformId") == "DEVELOPER_OPTION_LOGIN"
        )
        expected_ad = m.sha256_upper(m.sha256_upper("INNER" + "CRV") + "RDTOKEN")
        self.assertEqual(dev_call["AD"], expected_ad)
        self.assertEqual(
            dev_call["password"], m.sha256_upper(m.sha256_upper("secret") + "L" * 64)
        )

    def test_network_mode_labels_and_api(self):
        self.assertEqual(m.network_mode_label({"net_select": "WL_AND_5G"}), "5G/4G/3G Auto")
        self.assertEqual(m.network_mode_label({"net_select": "4G_AND_5G"}), "5G/4G")
        self.assertEqual(m.network_mode_label({"net_select": "Only_LTE"}), "4G Only")
        self.assertEqual(m.network_mode_label({}), "--")

        class ModeClient(m.RouterClient):
            def __init__(self):
                super().__init__("fake", "")
                self.logged_in = True
                self.dev_logged_in = True
                self.posts = []

            def raw_post(self, goform_id, params=None, need_ad=True, timeout=8.0):
                self.posts.append((goform_id, dict(params or {})))
                return {"result": "success"}

        c = ModeClient()
        c.set_network_mode("Only_LTE")
        self.assertEqual(
            c.posts[-1],
            ("SET_BEARER_PREFERENCE", {"BearerPreference": "Only_LTE"}),
        )

    def test_network_mode_task_switches_mode(self):
        class ModeTaskFake:
            def __init__(self):
                self.net_select = "WL_AND_5G"
                self.network_type = "LTE-NSA"
                self.calls = []

            def get_status(self, timeout=6.0):
                return {
                    "loginfo": "ok",
                    "net_select": self.net_select,
                    "network_type": self.network_type,
                    "network_provider_fullname": "Digi",
                    "wan_active_band": "LTE BAND 28",
                    "wan_active_channel": "9310",
                    "lte_pci": "1ac",
                    "cell_id": "ac9811e",
                    "lte_rsrp": "-105",
                    "lte_rsrq": "-15",
                    "lte_snr": "1",
                    "ppp_status": "ppp_connected",
                    "wan_ipaddr": "100.90.0.1",
                }

            def set_network_mode(self, value):
                self.calls.append(value)
                self.net_select = value
                self.network_type = "LTE" if value == "Only_LTE" else "LTE-NSA"
                return {"result": "success"}

        fake = ModeTaskFake()
        events = []

        def emit(kind, ev, data=None):
            events.append((kind, ev, data))

        m.task_apply_network_mode(fake, emit, "Only_LTE")
        self.assertEqual(fake.calls, ["Only_LTE"])
        self.assertEqual(fake.net_select, "Only_LTE")
        done = [d for k, ev, d in events if k == "mode" and ev == "done"][-1]
        self.assertTrue(done["ok"], done)
        self.assertIn("4G Only", done["message"])
        snapshot = [d for k, ev, d in events if k == "mode" and ev == "status_snapshot"][-1]
        self.assertEqual(snapshot["net_select"], "Only_LTE")

    def test_bad_password_raises_auth_error_once(self):
        class Bad(FakeRouter):
            def _json_request(self, method, path, params=None, timeout=6.0):
                self.calls.append((method, path, params))
                if params and params.get("goformId") == "LOGIN":
                    return {"result": "3"}
                return {}

        c = Bad()
        with self.assertRaises(m.RouterAuthError):
            c.login()
        logins = [p for _, _, p in c.calls if p and p.get("goformId") == "LOGIN"]
        self.assertEqual(len(logins), 1)


class PresetTaskTests(unittest.TestCase):
    class FakeLiveRouter:
        def __init__(self):
            self.mask = 0x8000000
            self.cell_pci = "428"
            self.cell_earfcn = "9310"
            self.band = "LTE BAND 28"
            self.pci = "1ac"
            self.earfcn = "9310"
            self.reboots = 0

        def get_status(self, timeout=6.0):
            return {
                "loginfo": "ok",
                "network_type": "LTE",
                "network_provider_fullname": "Digi",
                "wan_active_band": self.band,
                "wan_active_channel": self.earfcn,
                "lte_band": str(m.band_for_earfcn(self.earfcn)),
                "lte_pci": self.pci,
                "cell_id": "ac9811e",
                "lte_rsrp": "-100",
                "lte_rsrq": "-12",
                "lte_snr": "3",
                "ppp_status": "ppp_connected",
                "wan_ipaddr": "100.90.0.1",
                "lte_band_lock": m.hex_mask(self.mask),
                "lte_pci_lock": self.cell_pci,
                "lte_earfcn_lock": self.cell_earfcn,
                "lte_multi_ca_scell_info": "",
                "nr5g_action_nsa_band": "-1",
                "nr5g_action_channel": "-1",
                "ngbr_cell_info": "",
                "bandwidth": "20MHz",
            }

        def ensure_session(self, need_dev=False):
            pass

        def unlock_cell(self):
            self.cell_pci = ""
            self.cell_earfcn = ""
            return {"result": "success"}

        def set_cell(self, pci, earfcn):
            self.cell_pci = str(pci)
            self.cell_earfcn = str(earfcn)
            self.pci = format(int(pci), "x")
            self.earfcn = str(earfcn)
            self.band = f"LTE BAND {m.band_for_earfcn(earfcn)}"
            return {"result": "success"}

        def set_bands(self, mask):
            self.mask = mask
            band = m.band_for_mask(mask)[0]
            self.band = f"LTE BAND {band}"
            if band == 28:
                self.pci, self.earfcn = "1ac", "9310"
            elif band == 3:
                self.pci, self.earfcn = "1", "1650"
            else:
                self.pci, self.earfcn = "1", "500"
            return {"result": "success"}

    def run_preset(self, preset):
        fake = PresetTaskTests.FakeLiveRouter()

        def fake_ping(*args, **kwargs):
            ms = 30.0 if "28" in fake.band else 200.0
            return {"sent": 8, "recv": 8, "loss_pct": 0.0, "avg_ms": ms}

        def fake_down(*args, **kwargs):
            mbps = 5.0 if "28" in fake.band else 50.0
            return {"exit": 0, "mbps": mbps, "bytes": 1, "time_s": 0.1, "http": 200}

        def fake_up(*args, **kwargs):
            mbps = 2.0 if "28" in fake.band else 20.0
            return {"exit": 0, "mbps": mbps, "bytes": 1, "time_s": 0.1, "http": 200}

        events = []

        def emit(kind, ev, data=None):
            events.append((kind, ev, data))

        def fake_reboot(client, progress=None, timeout=160.0):
            fake.reboots += 1
            if progress:
                progress("fake reboot")
            return True

        with patch.object(m, "measure_ping", fake_ping), patch.object(
            m, "measure_download", fake_down
        ), patch.object(m, "measure_upload", fake_up), patch.object(
            m, "reboot_and_wait", fake_reboot
        ):
            m.task_band_scan(fake, emit, "singles", [28, 3], preset=preset)
        done = [d for k, ev, d in events if k == "bands" and ev == "done"][-1]
        results = [d for k, ev, d in events if k == "bands" and ev == "result"]
        return fake, done, results, events

    def test_ping_preset_applies_b28_and_preserves_matching_tower_lock(self):
        fake, done, results, events = self.run_preset("ping")
        self.assertTrue(done["ok"], done)
        self.assertEqual(done["preset"], "ping")
        self.assertIn("applied B28", done["message"])
        self.assertIn("kept tower lock PCI 428", done["message"])
        self.assertEqual(fake.mask, 0x8000000)
        self.assertEqual((fake.cell_pci, fake.cell_earfcn), ("428", "9310"))
        self.assertGreaterEqual(fake.reboots, 1)
        self.assertEqual(len(results), 2)

    def test_download_preset_applies_b3_and_clears_old_tower_lock(self):
        fake, done, results, events = self.run_preset("download")
        self.assertTrue(done["ok"], done)
        self.assertEqual(done["preset"], "download")
        self.assertIn("applied B3", done["message"])
        self.assertIn("previous tower lock cleared", done["message"])
        self.assertEqual(fake.mask, 0x4)
        self.assertEqual((fake.cell_pci, fake.cell_earfcn), ("", ""))
        self.assertEqual(fake.reboots, 1)  # unlock reboot before band tests


class TowerBatchTests(unittest.TestCase):
    class BatchRouter:
        def __init__(self, reachable):
            self.reachable = set(reachable)
            self.mask = 0x8000000
            self.cell_pci = "428"
            self.cell_earfcn = "9310"
            self.target = (428, 9310)
            self.pending = None
            self.reboots = 0

        def get_status(self, timeout=6.0):
            pci, earfcn = self.target
            band = m.band_for_earfcn(earfcn)
            st = {
                "loginfo": "ok",
                "net_select": "Only_LTE",
                "lte_band_lock": m.hex_mask(self.mask),
                "lte_pci_lock": self.cell_pci,
                "lte_earfcn_lock": self.cell_earfcn,
                "ngbr_cell_info": "",
            }
            if (pci, earfcn) in self.reachable:
                st.update(
                    {
                        "network_type": "LTE",
                        "wan_active_band": f"LTE BAND {band}",
                        "wan_active_channel": str(earfcn),
                        "lte_pci": format(pci, "x"),
                        "cell_id": "ac9811e",
                        "lte_rsrp": "-100",
                        "lte_rsrq": "-12",
                        "lte_snr": "3",
                        "ppp_status": "ppp_connected",
                        "wan_ipaddr": "100.90.0.1",
                        "bandwidth": "20MHz",
                    }
                )
            else:
                st.update(
                    {
                        "network_type": "NO_SERVICE",
                        "wan_active_band": "",
                        "wan_active_channel": "",
                        "lte_pci": "",
                        "cell_id": "",
                        "lte_rsrp": "",
                        "lte_rsrq": "",
                        "lte_snr": "",
                        "ppp_status": "ppp_disconnected",
                        "wan_ipaddr": "",
                        "bandwidth": "",
                    }
                )
            return st

        def ensure_session(self, need_dev=False):
            pass

        def set_bands(self, mask):
            self.mask = mask
            return {"result": "success"}

        def set_cell(self, pci, earfcn):
            self.cell_pci = str(pci)
            self.cell_earfcn = str(earfcn)
            self.pending = (int(pci), int(earfcn))
            return {"result": "success"}

        def unlock_cell(self):
            self.cell_pci = ""
            self.cell_earfcn = ""
            return {"result": "success"}

    def run_batch(self, targets, reachable):
        fake = TowerBatchTests.BatchRouter(reachable)
        events = []

        def emit(kind, ev, data=None):
            events.append((kind, ev, data))

        def fake_reboot(client, progress=None, timeout=160.0):
            client.reboots += 1
            if progress:
                progress("fake reboot")
            if client.pending is not None:
                client.target = client.pending
                client.pending = None
            return True

        def fast_wait(client, predicate, **kwargs):
            st = client.get_status()
            return (True, st) if predicate(st) else (False, st)

        def fake_ping(*args, **kwargs):
            _, earfcn = fake.target
            ms = 30.0 if earfcn == 9310 else 55.0
            return {
                "sent": 10,
                "recv": 10,
                "loss_pct": 0.0,
                "avg_ms": ms,
                "min_ms": ms - 1,
                "max_ms": ms + 1,
                "mdev_ms": 1.0,
            }

        def fake_down(*args, **kwargs):
            _, earfcn = fake.target
            return {
                "exit": 0,
                "mbps": 20.0 if earfcn == 9310 else 5.0,
                "bytes": 2_000_000,
                "time_s": 0.8,
                "http": 200,
            }

        def fake_up(*args, **kwargs):
            _, earfcn = fake.target
            return {
                "exit": 0,
                "mbps": 10.0 if earfcn == 9310 else 2.0,
                "bytes": 512_000,
                "time_s": 0.4,
                "http": 200,
            }

        with patch.object(m, "reboot_and_wait", fake_reboot), patch.object(
            m, "wait_for_status", fast_wait
        ), patch.object(m, "measure_ping", fake_ping), patch.object(
            m, "measure_download", fake_down
        ), patch.object(m, "measure_upload", fake_up):
            m.task_test_all_cells(fake, emit, targets)
        return fake, events

    def test_batch_tests_every_tower_and_restores_once(self):
        targets = [(428, 9310), (139, 1848), (1, 500)]
        fake, events = self.run_batch(targets, {(428, 9310), (139, 1848)})
        results = [d for k, ev, d in events if k == "cells" and ev == "result"]
        self.assertEqual(
            [(r["pci"], r["earfcn"]) for r in results], targets
        )
        self.assertEqual(
            [r["available"] for r in results], [True, True, False]
        )
        self.assertEqual(results[0]["upload_mbps"], 10.0)
        self.assertEqual(results[1]["download_mbps"], 5.0)
        self.assertEqual(results[1]["ping"]["avg_ms"], 55.0)
        self.assertEqual(results[2]["note"], "did not connect / no data path")
        done = [d for k, ev, d in events if k == "cells" and ev == "done"][-1]
        self.assertTrue(done["ok"], done)
        self.assertEqual(done["tested"], 3)
        self.assertEqual(done["reachable"], 2)
        self.assertIn("previous config restored", done["message"])
        self.assertEqual(fake.mask, 0x8000000)
        self.assertEqual((fake.cell_pci, fake.cell_earfcn), ("428", "9310"))
        self.assertEqual(fake.target, (428, 9310))
        # Two cell-lock reboot attempts + one final restore reboot.
        self.assertEqual(fake.reboots, 3)
        snaps = [
            d for k, ev, d in events if k == "cells" and ev == "status_snapshot"
        ]
        self.assertEqual(snaps[-1]["lte_pci_lock"], "428")
        progress = [
            d for k, ev, d in events if k == "cells" and ev == "progress"
        ]
        self.assertTrue(any("[3/3]" in p for p in progress))
        done_i = max(
            i for i, (k, ev, _) in enumerate(events) if k == "cells" and ev == "done"
        )
        result_i = [
            i
            for i, (k, ev, _) in enumerate(events)
            if k == "cells" and ev == "result"
        ]
        self.assertTrue(all(i < done_i for i in result_i))

    def test_batch_single_serving_tower_skips_reboot(self):
        fake, events = self.run_batch([(428, 9310)], {(428, 9310)})
        done = [d for k, ev, d in events if k == "cells" and ev == "done"][-1]
        self.assertTrue(done["ok"], done)
        self.assertIn("previous config unchanged", done["message"])
        self.assertEqual(fake.reboots, 0)

    def test_towers_table_shows_up_and_fits_min_width(self):
        class FakeScreen:
            def __init__(self, h=28, w=100):
                self.h, self.w = h, w
                self.rows = [[" "] * w for _ in range(h)]

            def getmaxyx(self):
                return self.h, self.w

            def erase(self):
                self.rows = [[" "] * self.w for _ in range(self.h)]

            def refresh(self):
                pass

            def addnstr(self, y, x, s, n, attr=0):
                for i, ch in enumerate(str(s)[:n]):
                    if 0 <= y < self.h and 0 <= x + i < self.w:
                        self.rows[y][x + i] = ch

            def text(self, y):
                return "".join(self.rows[y])

        class DummyColors:
            title = bold = dim = reverse = good = warn = bad = info = accent = border = 0

            def level(self, level):
                return 0

        st = {
            "loginfo": "ok",
            "network_type": "LTE",
            "wan_active_band": "LTE BAND 28",
            "wan_active_channel": "9310",
            "lte_pci": "1ac",
            "cell_id": "ac9811e",
            "lte_rsrp": "-104",
            "lte_rsrq": "-14",
            "lte_snr": "3",
            "ppp_status": "ppp_connected",
            "lte_band_lock": "0x008000000",
            "lte_pci_lock": "428",
            "lte_earfcn_lock": "9310",
            "ngbr_cell_info": "9310,428,-14,-104,-70;1848,139,-11,-101,-68;",
        }
        state = m.AppState()
        state.tab = 2
        state.connected = True
        state.status = st
        m.update_neighbors(state, st)
        state.cell_results[(9310, 428)] = {
            "pci": 428,
            "earfcn": 9310,
            "available": True,
            "ping": {"avg_ms": 35.0, "loss_pct": 0.0},
            "download_mbps": 12.3,
            "upload_mbps": 4.5,
            "fhd_ok": False,
            "score": 60.0,
        }
        screen = FakeScreen()
        m.draw_screen(screen, DummyColors(), state)
        header = screen.text(4)
        for col in ("PCI", "Band", "EARFCN", "RSRP", "RSRQ", "Ping", "Down", "Up"):
            self.assertIn(col, header)
        self.assertNotIn("~", header)
        data_row = screen.text(6)
        self.assertIn("428", data_row)
        self.assertIn("12.3", data_row)
        self.assertIn("4.5", data_row)


if __name__ == "__main__":
    unittest.main()
