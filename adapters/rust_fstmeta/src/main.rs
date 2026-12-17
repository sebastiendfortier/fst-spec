use std::io::{self, BufRead, Write};

use serde::Deserialize;
use serde_json::{json, Value};

#[derive(Deserialize)]
struct Request {
    op: String,
    id: String,
    #[serde(default)]
    hex: Option<String>,
    #[serde(default)]
    datev: Option<i32>,
    #[serde(default)]
    dateo: Option<i32>,
    #[serde(default)]
    deet: Option<i32>,
    #[serde(default)]
    npas: Option<i32>,
    #[serde(default)]
    stamp: Option<i32>,
    #[serde(default)]
    hours: Option<f64>,
    #[serde(default)]
    ip: Option<i32>,
    #[serde(default)]
    level: Option<f64>,
    #[serde(default)]
    kind: Option<i32>,
    #[serde(default)]
    value: Option<f64>,
    #[serde(default)]
    nomvar: Option<String>,
    #[serde(default)]
    nature: Option<String>,
    #[serde(default)]
    ip1: Option<i32>,
    #[serde(default)]
    ip2: Option<i32>,
    #[serde(default)]
    ip3: Option<i32>,
    #[serde(default)]
    raw: Option<String>,
    #[serde(default)]
    etiket_format: Option<String>,
    #[serde(default)]
    label: Option<String>,
    #[serde(default)]
    run: Option<String>,
    #[serde(default)]
    implementation: Option<String>,
    #[serde(default)]
    ensemble_member: Option<String>,
    #[serde(default)]
    typvar: Option<String>,
    #[serde(default)]
    datyp: Option<i32>,
    #[serde(default)]
    letter: Option<String>,
    #[serde(default)]
    grtyp: Option<String>,
    #[serde(default)]
    ig1: Option<i32>,
    #[serde(default)]
    ig2: Option<i32>,
    #[serde(default)]
    ig3: Option<i32>,
    #[serde(default)]
    ig4: Option<i32>,
    #[serde(default)]
    rows: Option<Vec<DedupRowIn>>,
    #[serde(default)]
    apply_hy_rule: Option<bool>,
    #[serde(default)]
    drop_deleted: Option<bool>,
}

#[derive(Deserialize)]
struct DedupRowIn {
    #[serde(default)]
    dltf: i32,
    #[serde(default)]
    nomvar: String,
    #[serde(default)]
    ni: i32,
    #[serde(default)]
    nj: i32,
    #[serde(default)]
    nk: i32,
    #[serde(default)]
    ip1: i32,
    #[serde(default)]
    ip2: i32,
    #[serde(default)]
    ip3: i32,
    #[serde(default)]
    grtyp: String,
    #[serde(default)]
    ig1: i32,
    #[serde(default)]
    ig2: i32,
    #[serde(default)]
    ig3: i32,
    #[serde(default)]
    ig4: i32,
    #[serde(default)]
    deet: i32,
    #[serde(default)]
    npas: i32,
    #[serde(default)]
    etiket: String,
    #[serde(default)]
    dateo: i32,
}

fn encode_raw_grid_fields(ip1: i32, ip2: i32, ip3: i32, ig1: i32, ig2: i32, ig3: i32, ig4: i32) -> Vec<u8> {
    let mut e = vec![0u8; 72];
    let mut set = |i: usize, v: u32| e[i * 4..i * 4 + 4].copy_from_slice(&v.to_be_bytes());
    let ig2u = ig2 as u32;
    set(7, ((ig4 as u32) << 8) | ((ig2u >> 16) & 0xFF));
    set(8, ((ig1 as u32) << 8) | ((ig2u >> 8) & 0xFF));
    set(9, ((ig3 as u32) << 8) | (ig2u & 0xFF));
    set(14, (ip1 as u32) << 4);
    set(15, (ip2 as u32) << 4);
    set(16, (ip3 as u32) << 4);
    e
}

fn decode_hex_72(hex: &str) -> Result<[u8; 72], String> {
    let bytes = hex.as_bytes();
    if bytes.len() != 144 {
        return Err(format!("expected 144 hex chars, got {}", bytes.len()));
    }
    let mut out = [0u8; 72];
    for i in 0..72 {
        let s = std::str::from_utf8(&bytes[i * 2..i * 2 + 2]).map_err(|e| e.to_string())?;
        out[i] = u8::from_str_radix(s, 16).map_err(|e| e.to_string())?;
    }
    Ok(out)
}

fn stamp_to_iso(stamp: i32) -> Option<String> {
    let s = fstmeta::dates::stamp_to_string(stamp);
    if s.is_empty() {
        return None;
    }
    if s.len() == 10 {
        Some(format!(
            "{}-{}-{}T{}:00:00",
            &s[0..4],
            &s[4..6],
            &s[6..8],
            &s[8..10]
        ))
    } else if s.len() == 16 {
        Some(format!(
            "{}-{}-{}T{}",
            &s[0..4],
            &s[4..6],
            &s[6..8],
            &s[8..16]
        ))
    } else {
        Some(s)
    }
}

fn handle_request(req: Request) -> Value {
    let id = req.id;
    match req.op.as_str() {
        "l1_decode_key72" => {
            let hex = match req.hex {
                Some(h) => h,
                None => return json!({"id": id, "ok": false, "error": "missing hex"}),
            };
            let buf = match decode_hex_72(&hex) {
                Ok(b) => b,
                Err(e) => return json!({"id": id, "ok": false, "error": e}),
            };
            match fstmeta::record::decode_entry(&buf, "spec.fst") {
                Ok(row) => json!({
                    "id": id,
                    "ok": true,
                    "result": {
                        "dltf": row.dltf,
                        "lng": row.lng as i64,
                        "addr": row.addr,
                        "deet": row.deet,
                        "nbits": row.nbits,
                        "ni": row.ni,
                        "nj": row.nj,
                        "nk": row.nk,
                        "grtyp": row.grtyp.to_string(),
                        "datyp": row.datyp,
                        "npas": row.npas,
                        "ig1": row.ig1,
                        "ig2": row.ig2,
                        "ig3": row.ig3,
                        "ig4": row.ig4,
                        "ip1": row.ip1,
                        "ip2": row.ip2,
                        "ip3": row.ip3,
                        "nomvar": row.nomvar,
                        "typvar": row.typvar,
                        "etiket": row.etiket,
                        "datev": row.datev,
                        "dateo": row.dateo,
                    }
                }),
                Err(e) => json!({"id": id, "ok": false, "error": e.to_string()}),
            }
        }
        "l2_origin_date" => {
            let dateo = fstmeta::dates::origin_date(
                req.datev.unwrap_or(0),
                req.deet.unwrap_or(0),
                req.npas.unwrap_or(0),
            );
            json!({"id": id, "ok": true, "result": {"dateo": dateo}})
        }
        "l2_incdatr" => {
            let stamp = fstmeta::dates::incdatr(req.stamp.unwrap_or(0), req.hours.unwrap_or(0.0));
            json!({"id": id, "ok": true, "result": {"stamp": stamp}})
        }
        "l2_npas_from_origin" => {
            let npas = fstmeta::dates::npas_from_origin(
                req.dateo.unwrap_or(0),
                req.datev.unwrap_or(0),
                req.deet.unwrap_or(0),
            );
            json!({"id": id, "ok": true, "result": {"npas": npas}})
        }
        "l2_stamp_to_iso" => {
            let iso = stamp_to_iso(req.stamp.unwrap_or(0));
            json!({"id": id, "ok": true, "result": {"iso": iso}})
        }
        "l3_decode_ip" => {
            let ip = req.ip.unwrap_or(0);
            let (kind, value) = fstmeta::convip::decode_ip_kind(ip);
            let pkind = fstmeta::convip::decode_ip_plus(ip).kind;
            json!({
                "id": id,
                "ok": true,
                "result": {
                    "kind": kind,
                    "value": value,
                    "pkind": pkind,
                }
            })
        }
        "l3_encode_ip1" => {
            let _ = (req.level, req.kind);
            json!({"id": id, "skipped": true, "reason": "fstmeta has no encode_ip1"})
        }
        "l3_is_surface" => {
            let surf = fstmeta::convip::is_surface(req.kind.unwrap_or(-1), req.value.unwrap_or(0.0));
            json!({"id": id, "ok": true, "result": {"is_surface": surf}})
        }
        "l3_build_interval" => {
            let nv = req.nomvar.as_deref().unwrap_or("");
            let interval = fstmeta::convip::build_interval(
                nv,
                req.ip1.unwrap_or(0),
                req.ip2.unwrap_or(0),
                req.ip3.unwrap_or(0),
            )
            .map(|iv| {
                json!({
                    "ip": iv.ip,
                    "low": iv.low,
                    "high": iv.high,
                    "kind": iv.kind,
                })
            });
            json!({"id": id, "ok": true, "result": {"interval": interval}})
        }
        "l3_build_interval_strict" => {
            let nv = req.nomvar.as_deref().unwrap_or("");
            let interval = fstmeta::convip::build_interval_strict(
                nv,
                req.ip1.unwrap_or(0),
                req.ip2.unwrap_or(0),
                req.ip3.unwrap_or(0),
            )
            .map(|iv| {
                json!({
                    "ip": iv.ip,
                    "low": iv.low,
                    "high": iv.high,
                    "kind": iv.kind,
                })
            });
            json!({"id": id, "ok": true, "result": {"interval": interval}})
        }
        "l3_build_interval_legacy" => {
            let nv = req.nomvar.as_deref().unwrap_or("");
            let nat = match req.nature.as_deref().unwrap_or("instantaneous") {
                "accumulated" => fstmeta::convip::VarNature::Accumulated,
                _ => fstmeta::convip::VarNature::Instantaneous,
            };
            let interval = fstmeta::convip::build_interval_legacy(
                nv,
                nat,
                req.ip1.unwrap_or(0),
                req.ip2.unwrap_or(0),
                req.ip3.unwrap_or(0),
            )
            .map(|iv| {
                json!({
                    "ip": iv.ip,
                    "low": iv.low,
                    "high": iv.high,
                    "kind": iv.kind,
                })
            });
            json!({"id": id, "ok": true, "result": {"interval": interval}})
        }
        "l4_parse_etiket" => {
            let raw = req.raw.as_deref().unwrap_or("");
            let fmt = req.etiket_format.as_deref().unwrap_or("");
            let parsed = fstmeta::etiket::parse_etiket_fstpy(raw, fmt);
            json!({
                "id": id,
                "ok": true,
                "result": {
                    "label": parsed.label,
                    "run": parsed.run,
                    "implementation": parsed.implementation,
                    "ensemble_member": parsed.ensemble_member,
                    "etiket_format": parsed.format,
                }
            })
        }
        "l4_rebuild_etiket" => {
            let opt = |s: Option<String>| s.filter(|x| !x.is_empty());
            let parsed = fstmeta::etiket::ParsedEtiket {
                label: req.label.unwrap_or_default(),
                run: opt(req.run),
                implementation: opt(req.implementation),
                ensemble_member: opt(req.ensemble_member),
                format: req.etiket_format.unwrap_or_default(),
            };
            match fstmeta::etiket::rebuild_etiket(&parsed) {
                Ok(et) => json!({"id": id, "ok": true, "result": {"etiket": et}}),
                Err(e) => json!({"id": id, "ok": false, "error": e}),
            }
        }
        "l4_parse_typvar" => {
            let tv = req.typvar.as_deref().unwrap_or("");
            let flags = fstmeta::dict::typvar_flags(tv);
            let has = |name: &str| flags.iter().any(|&f| f == name);
            json!({
                "id": id,
                "ok": true,
                "result": {
                    "multiple_modifications": has("multiple_modifications"),
                    "zapped": has("zapped"),
                    "filtered": has("filtered"),
                    "interpolated": has("interpolated"),
                    "unit_converted": has("unit_converted"),
                    "bounded": has("bounded"),
                    "missing_data": has("missing_data"),
                    "ensemble_extra_info": has("ensemble_extra_info"),
                    "masks": has("masks"),
                    "masked": has("masked"),
                }
            })
        }
        "l4_decode_datyp" => {
            let d = req.datyp.unwrap_or(0);
            match fstmeta::datyp::decode_full(d) {
                Some(info) => json!({
                    "id": id,
                    "ok": true,
                    "result": {
                        "letter": info.letter,
                        "base": info.base,
                        "compressed": info.compressed,
                        "missing_values": info.missing_values,
                    }
                }),
                None => json!({
                    "id": id,
                    "ok": true,
                    "result": {
                        "letter": Value::Null,
                        "base": Value::Null,
                        "compressed": d >= 0 && (d & 128) != 0,
                        "missing_values": d >= 0 && (d & 64) != 0,
                    }
                }),
            }
        }
        "l4_datyp_from_letter" => {
            let letter = req.letter.as_deref().unwrap_or("");
            match fstmeta::datyp::from_letter(letter) {
                Some(d) => json!({"id": id, "ok": true, "result": {"datyp": d}}),
                None => json!({"id": id, "ok": false, "error": format!("invalid datyp letter: {letter}")}),
            }
        }
        "l5_cigaxg" => {
            let g = req.grtyp.as_deref().unwrap_or("").trim();
            let (ig1, ig2, ig3, ig4) = (
                req.ig1.unwrap_or(0),
                req.ig2.unwrap_or(0),
                req.ig3.unwrap_or(0),
                req.ig4.unwrap_or(0),
            );
            match g {
                "E" => {
                    let (xg1, xg2, xg3, xg4) = fstmeta::grid::decode_egrid_ig(ig1, ig2, ig3, ig4);
                    json!({"id": id, "ok": true, "result": {"xg1": xg1, "xg2": xg2, "xg3": xg3, "xg4": xg4}})
                }
                "L" => {
                    let (xg1, xg2, xg3, xg4) = fstmeta::grid::decode_lgrid_ig(ig1, ig2, ig3, ig4);
                    json!({"id": id, "ok": true, "result": {"xg1": xg1, "xg2": xg2, "xg3": xg3, "xg4": xg4}})
                }
                "N" | "S" => match fstmeta::grid::decode_ps_ig(g == "N", ig1, ig2, ig3, ig4) {
                    Some((xg1, xg2, xg3, xg4)) => {
                        json!({"id": id, "ok": true, "result": {"xg1": xg1, "xg2": xg2, "xg3": xg3, "xg4": xg4}})
                    }
                    None => json!({"id": id, "ok": false, "error": "decode_ps_ig returned None"}),
                },
                "A" | "B" | "G" => {
                    let (xg1, xg2, xg3, xg4) = fstmeta::grid::decode_abg_ig(ig1, ig2);
                    json!({"id": id, "ok": true, "result": {"xg1": xg1, "xg2": xg2, "xg3": xg3, "xg4": xg4}})
                }
                "C" => {
                    let (xg1, xg2, xg3, xg4) = fstmeta::grid::decode_cgrid_ig(ig1, ig2, ig3, ig4);
                    json!({"id": id, "ok": true, "result": {"xg1": xg1, "xg2": xg2, "xg3": xg3, "xg4": xg4}})
                }
                "H" => {
                    let (xg1, xg2, xg3, xg4) = fstmeta::grid::decode_hgrid_ig(ig1, ig2, ig3, ig4);
                    json!({"id": id, "ok": true, "result": {"xg1": xg1, "xg2": xg2, "xg3": xg3, "xg4": xg4}})
                }
                "+" => {
                    let (xg1, xg2, xg3, xg4) = fstmeta::grid::decode_plus_ig(ig1, ig2, ig3, ig4);
                    json!({"id": id, "ok": true, "result": {"xg1": xg1, "xg2": xg2, "xg3": xg3, "xg4": xg4}})
                }
                _ => json!({"id": id, "skipped": true, "reason": format!("fstmeta::grid does not decode cigaxg for grtyp={g}")}),
            }
        }
        "l7_dedup_descriptors" => {
            let input_rows = req.rows.unwrap_or_default();
            let rows: Vec<fstmeta::record::RecordRow> = input_rows
                .into_iter()
                .enumerate()
                .map(|(idx, r)| fstmeta::record::RecordRow {
                    path: "spec.fst".to_string(),
                    storage: "xdf".to_string(),
                    nomvar: r.nomvar,
                    typvar: "P".to_string(),
                    etiket: r.etiket,
                    etiket_base: String::new(),
                    etiket_format: String::new(),
                    grtyp: r.grtyp.chars().next().unwrap_or(' '),
                    ip1: r.ip1,
                    ip2: r.ip2,
                    ip3: r.ip3,
                    ig1: r.ig1,
                    ig2: r.ig2,
                    ig3: r.ig3,
                    ig4: r.ig4,
                    ni: r.ni,
                    nj: r.nj,
                    nk: r.nk,
                    datyp: 5,
                    nbits: 32,
                    deet: r.deet,
                    npas: r.npas,
                    dateo: r.dateo,
                    datev: 0,
                    dltf: r.dltf,
                    addr: idx as i64,
                    lng: 0.0,
                    level: None,
                    vgrid_set: None,
                    is_diag_level: false,
                    masked: false,
                    masks: false,
                    description: None,
                    unit: None,
                    opendata_id: None,
                    cf_id: None,
                    codes: None,
                    source: None,
                    status: None,
                    raw: encode_raw_grid_fields(r.ip1, r.ip2, r.ip3, r.ig1, r.ig2, r.ig3, r.ig4),
                })
                .collect();
            let kept = fstmeta::dedup::dedup_descriptor_rows(
                rows,
                req.apply_hy_rule.unwrap_or(true),
                req.drop_deleted.unwrap_or(false),
            );
            let indices: Vec<i64> = kept.into_iter().map(|r| r.addr).collect();
            json!({"id": id, "ok": true, "result": {"kept_indices": indices}})
        }
        other => json!({"id": id, "skipped": true, "reason": format!("unsupported op {other}")}),
    }
}

fn main() {
    let stdin = io::stdin();
    let stdout = io::stdout();
    let mut out = io::BufWriter::new(stdout.lock());
    for line in stdin.lock().lines() {
        let line = match line {
            Ok(l) => l,
            Err(_) => break,
        };
        let trimmed = line.trim();
        if trimmed.is_empty() {
            continue;
        }
        let resp = match serde_json::from_str::<Request>(trimmed) {
            Ok(req) => handle_request(req),
            Err(e) => json!({"id": "unknown", "ok": false, "error": e.to_string()}),
        };
        writeln!(out, "{resp}").unwrap();
    }
    out.flush().unwrap();
}
