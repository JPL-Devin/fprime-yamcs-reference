# FprimeYamcsReference F´ project

This is a basic project that shows F Prime/YAMCS integration. It has two key features:

1. It uses `Drv.Udp` as the communication driver
2. It has YAMCS and F Prime/YAMCS packages in `requirements.txt`
3. It frames both links with CCSDS USLP (CCSDS 732.1-B-3): `Svc.Ccsds.UslpFramer` on the downlink,
   `Svc.Ccsds.UslpDeframer` and `Svc.FrameDetectors.CcsdsUslpFrameDetector` on the uplink
   (`FprimeYamcsReference/ComCcsdsUslp`), and `frameType: "USLP"` on both YAMCS frame links (`yamcs/etc`)

## Building

Install the tooling into a virtual environment first: `python3 -m venv fprime-venv && . fprime-venv/bin/activate &&
pip install -r requirements.txt`. `requirements.txt` includes the framework's `lib/fprime/requirements.txt`, which
carries `fprime-gds`, `fprime-yamcs`, `yamcs-client`, and `fprime-xtce`.

Building is done in the standard F Prime way:

1. `fprime-util generate`
2. `fprime-util build`

## Running

Run `fprime-yamcs` from the project root and open `http://localhost:8090` in your browser! `fprime-gds.yml` passes
`--communication-selection udp`, so the deployment's `Drv.Udp` talks to YAMCS directly instead of through the
`fprime-yamcs-comm` bridge that `fprime-yamcs` starts by default for TCP/UART deployments,
`--yamcs-config-dir yamcs`, the YAMCS configuration whose frame links use USLP, and
`--application-arguments -p 50000 -a 0.0.0.0`.
Running the binary by hand: `./FprimeYamcsReference_YamcsDeployment -a 127.0.0.1 -p 50000`.

## USLP profile

| Link | F Prime | YAMCS (`yamcs/etc/yamcs.fprime-project.yaml`) |
| --- | --- | --- |
| Downlink | `UslpFramer`: fixed-length frames of `ComCfg.UslpFrameFixedSize` octets, VCID 1, MAP 0, 4-octet VCF count, construction rule 000, CRC16 | `UDP_TM_IN`: `frameType: "USLP"`, `frameLength`, `errorDetection: CRC16`, `vcId: 1` |
| Uplink | `UslpDeframer`: variable-length frames, VCID 1, MAP 0, construction rule 111, CRC16 | `UDP_TC_OUT`: `frameType: "USLP"`, `maxFrameLength`, `errorDetection: CRC16`, `vcId: 1`, `mapId: 0`, `vcfCountLength: 0` |

`fprime-yamcs` sets the YAMCS frame lengths from the dictionary constant `ComCfg.TmFrameFixedSize`, so
`ComCfg.UslpFrameFixedSize` is defined equal to it.
