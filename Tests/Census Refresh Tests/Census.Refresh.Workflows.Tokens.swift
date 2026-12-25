#if Refresh
    import Byte
    import Census
    import Census_Refresh
    import Git
    import GitHub_API
    import GitHub_API_Identity
    import HTTP
    import HTTP_Client
    import IETF_RFC_9110
    import Time

    enum Tokens {
        static func workflows() -> Census.Refresh.Workflows {
            let published = HTTP.Client.answered { _ in .init(status: .ok, headers: [], content: [Byte](utf8: Self.published)) }
            return .init(keys: .init(over: published, now: { .init(secondsSinceUnixEpoch: 1_800_000_000) }), audience: "https://census.example", senders: [.fleet(of: "stack"), Self.sender])
        }

        static let sender = Census.Refresh.Workflows.Sender(
            repository: .init(owner: "stack", name: "runner"),
            files: [".github/workflows/sweep.yml"],
            branch: "main",
            kinds: [.readings, .sweeps]
        )

        static let published =
            #"{"keys":[{"use":"sig","alg":"RS256","kid":"invented","kty":"RSA","n":"ofgWCuLjybRlzo0tZWJjNiuSfb4p4fAkd_wWJcyQ"#
            + "oTbji9k0l8W26mPddxHmfHQp-Vaw-4qPCJrcS2mJPMEzP1Pt0Bm4d4QlL-yRT-SFd2lZS-pCgNMsD1W_YpRPEwOWvG6b32690r2jZ47soMZo9w"
            + "Gzjb_7OMg0LOL-bSf63kpaSHSXndS5z5rexMdbBYUsLA9e-KXBdQOS-UTo7WTBEMa2R2CapHg665xsmtdVMTBQY4uDZlxvb3qCo5ZwKh9kG4LT"
            + #"6_I5IhlJH7aGhyxXFvUK-DWNmoudF8NAco9_h9iaGNj8q2ethFkMLs91kzk2PAcDTW9gb54h4FRWyuXpoQ","e":"AQAB"}]}"#

        static let sweep =
            "eyJhbGciOiJSUzI1NiIsImtpZCI6ImludmVudGVkIiwidHlwIjoiSldUIn0.eyJpc3MiOiJodHRwczovL3Rva2VuLmFjdGlvbnMuZ2l0aHVidX"
            + "NlcmNvbnRlbnQuY29tIiwiYXVkIjoiaHR0cHM6Ly9jZW5zdXMuZXhhbXBsZSIsImV4cCI6MTgwMDAwMDMwMCwicmVwb3NpdG9yeSI6InN0YWNr"
            + "Ly5naXRodWIiLCJyZWYiOiJyZWZzL2hlYWRzL21haW4iLCJ3b3JrZmxvd19yZWYiOiJzdGFjay8uZ2l0aHViLy5naXRodWIvd29ya2Zsb3dzL3"
            + "N3ZWVwLWxpbnV4LnltbEByZWZzL2hlYWRzL21haW4iLCJqb2Jfd29ya2Zsb3dfcmVmIjoic3RhY2svLmdpdGh1Yi8uZ2l0aHViL3dvcmtmbG93"
            + "cy9zd2VlcC55bWxAcmVmcy9oZWFkcy9tYWluIn0.ZJOcE9xXUZT98lh5PFha1WKii1xYfj5g3ouL9Kb9HE7G3b7mvsiZ8FBeqbEaLFRmMMEi1C"
            + "dw-DFzA_ogRE3xS07bHgt2jXbosdra0JEA5tDWuMkjs7Cts8Rrg6C23u9R0RoPu1ve6HDSI_foCAlbJc61dasETkY7RP2IvESDrXXJXLxQMdlR"
            + "ow6rDxXLVHXfEvKXzXbkdB6OigKnmTBM-2P8JWKy5O3iaZ79eZOV4Hj6tE0ypf67ZLifHdSf8zJJ5cUI1CAmQqTbniJEbMvEvpFTdjMrID0-r8"
            + "wHYWyyuU6ywsYWgyXDEsxbrDuS2YN9gqrzWcss_QCMBV3GVupI3A"

        static let repository =
            "eyJhbGciOiJSUzI1NiIsImtpZCI6ImludmVudGVkIiwidHlwIjoiSldUIn0.eyJpc3MiOiJodHRwczovL3Rva2VuLmFjdGlvbnMuZ2l0aHVidX"
            + "NlcmNvbnRlbnQuY29tIiwiYXVkIjoiaHR0cHM6Ly9jZW5zdXMuZXhhbXBsZSIsImV4cCI6MTgwMDAwMDMwMCwicmVwb3NpdG9yeSI6InN0YWNr"
            + "L290aGVyIiwicmVmIjoicmVmcy9oZWFkcy9tYWluIiwid29ya2Zsb3dfcmVmIjoic3RhY2svb3RoZXIvLmdpdGh1Yi93b3JrZmxvd3Mvc3dlZX"
            + "AtbGludXgueW1sQHJlZnMvaGVhZHMvbWFpbiIsImpvYl93b3JrZmxvd19yZWYiOiJzdGFjay9vdGhlci8uZ2l0aHViL3dvcmtmbG93cy9zd2Vl"
            + "cC55bWxAcmVmcy9oZWFkcy9tYWluIn0.GuDY9Ms9BIh0DqpapYTTjkDOowcq8LILgNB7z9lsS90bGUHgyuGZ8T3yrN8Hd-8jH8y27Sq_X81oab"
            + "I-MDoqVSeTBFG-Dk1nkoUrN-Qi1L5OzBEUDpUWDWWIq5L5z3Nl8XTho9-vr0BBZgnuM-3gsXU3bAG7XJjmS4DnTfGTcIQXvenRkCfICN9kM88_"
            + "hsSE78oJo74DFHDtV3EGuwyWVyWnyQuHii4s6fgLZ3L9Wfr4YZe_H9RD3Cgc4vmNh8u-zbygJyilNjG5THKtKhCm8W1ye6WDf0wPhdi1-YSflh"
            + "zpCOLBS5nHyt2OgX3QN-wYwjarAp-h0EXwgxR3oig8cw"

        static let owner =
            "eyJhbGciOiJSUzI1NiIsImtpZCI6ImludmVudGVkIiwidHlwIjoiSldUIn0.eyJpc3MiOiJodHRwczovL3Rva2VuLmFjdGlvbnMuZ2l0aHVidX"
            + "NlcmNvbnRlbnQuY29tIiwiYXVkIjoiaHR0cHM6Ly9jZW5zdXMuZXhhbXBsZSIsImV4cCI6MTgwMDAwMDMwMCwicmVwb3NpdG9yeSI6Im90aGVy"
            + "Ly5naXRodWIiLCJyZWYiOiJyZWZzL2hlYWRzL21haW4iLCJ3b3JrZmxvd19yZWYiOiJvdGhlci8uZ2l0aHViLy5naXRodWIvd29ya2Zsb3dzL3"
            + "N3ZWVwLWxpbnV4LnltbEByZWZzL2hlYWRzL21haW4iLCJqb2Jfd29ya2Zsb3dfcmVmIjoib3RoZXIvLmdpdGh1Yi8uZ2l0aHViL3dvcmtmbG93"
            + "cy9zd2VlcC55bWxAcmVmcy9oZWFkcy9tYWluIn0.P10ykgzq2UZxuNujGx0ZC0-sjMRalr-PNAFtNrXH1WLzRV50qrdp6Q695MUIObKSzFVFT2"
            + "fx-VihxGNbhlPti-xd3j6H5zJ1puhozhD2V0Gc8cOD1prngT9kjqVGHBV_xcUjuNa12rwgqgLtJiI2YgtyOJ1GzuC8Mm5kp8G4zHBSxrhi7Dyl"
            + "P323l6AFNva7NCfT_EbOwP9jEWf6afXRFkh5nAzwrEni334HJ92dfO9e1kZvwlElpxCtoMlrHbV1OnzBjc3Rptqfp4NseSSZMWOj4w55Q7xBIm"
            + "E_QzDX05iQCTG17CfphDQb-Ginmx2Qohf7W7GszDEAmA6h6xRqWQ"

        static let workflow =
            "eyJhbGciOiJSUzI1NiIsImtpZCI6ImludmVudGVkIiwidHlwIjoiSldUIn0.eyJpc3MiOiJodHRwczovL3Rva2VuLmFjdGlvbnMuZ2l0aHVidX"
            + "NlcmNvbnRlbnQuY29tIiwiYXVkIjoiaHR0cHM6Ly9jZW5zdXMuZXhhbXBsZSIsImV4cCI6MTgwMDAwMDMwMCwicmVwb3NpdG9yeSI6InN0YWNr"
            + "Ly5naXRodWIiLCJyZWYiOiJyZWZzL2hlYWRzL21haW4iLCJ3b3JrZmxvd19yZWYiOiJzdGFjay8uZ2l0aHViLy5naXRodWIvd29ya2Zsb3dzL3"
            + "N3ZWVwLWxpbnV4LnltbEByZWZzL2hlYWRzL21haW4iLCJqb2Jfd29ya2Zsb3dfcmVmIjoic3RhY2svLmdpdGh1Yi8uZ2l0aHViL3dvcmtmbG93"
            + "cy9vdGhlci55bWxAcmVmcy9oZWFkcy9tYWluIn0.Hrde9jvFmXbAbDhdRzvvpyBeORImwlM2y1W-8d6tn5vS6-ox77jYLlyg_OYqj85WehM4QP"
            + "UuvtHqSufLpcFP_9i1EckYtIGqDQse1IFwJhBA0SGE0G2juQLnWKLuLREfxLZrV88sRgsbP_TSabeZIPcWJp14Rm9FVqPQ4oLJRbzRoTmbjeG2"
            + "XVAsn9l6TbfU4qfSjls6FpJefISqtGpn-viESMSFe2HOoCoHewDHKC8dxs0yWisUiRaTGCzFi5dGeyheTcxashY5YKwUrmwn6W70MeO7NfRYs9"
            + "1ABBmTWFp5L-c5SbcsYTOOneHwdUaZ-DuP99sp20Do1kCjdoLQiw"

        static let branch =
            "eyJhbGciOiJSUzI1NiIsImtpZCI6ImludmVudGVkIiwidHlwIjoiSldUIn0.eyJpc3MiOiJodHRwczovL3Rva2VuLmFjdGlvbnMuZ2l0aHVidX"
            + "NlcmNvbnRlbnQuY29tIiwiYXVkIjoiaHR0cHM6Ly9jZW5zdXMuZXhhbXBsZSIsImV4cCI6MTgwMDAwMDMwMCwicmVwb3NpdG9yeSI6InN0YWNr"
            + "Ly5naXRodWIiLCJyZWYiOiJyZWZzL2hlYWRzL290aGVyIiwid29ya2Zsb3dfcmVmIjoic3RhY2svLmdpdGh1Yi8uZ2l0aHViL3dvcmtmbG93cy"
            + "9zd2VlcC1saW51eC55bWxAcmVmcy9oZWFkcy9vdGhlciIsImpvYl93b3JrZmxvd19yZWYiOiJzdGFjay8uZ2l0aHViLy5naXRodWIvd29ya2Zs"
            + "b3dzL3N3ZWVwLnltbEByZWZzL2hlYWRzL290aGVyIn0.GVlak98c216KPkKh0zMan12wzkWH4p8sHFwwII8JBklSE1hU7N2e1WVUEzEAm06OVA"
            + "HMp6Jyzl6lBQu_Mas6mq4KpG0MUXjsQsZn5EVbB1S6B0H4G-WAZ7CShYiJ6HUuG3StWDkmLZ9z0cNT2R4FJJcMsx5rr4yTP1xfnN4KTOVh9GuR"
            + "-bpzMiw_6gtqQeUn0ecM4QaZF2I2yn5emGoUIPAhFZhrcfDTwXU9xE8qaj0N_cmNrCBLicxA4Nq_8wmDAQz-AQJ6U_z4_juaHu0jCmbZ9fTTTb"
            + "MwF_AJyQncP-WWShPOT6eb525ijSDggfZG92YoNkl6PcxLogDCmSEKpg"

        static let audience =
            "eyJhbGciOiJSUzI1NiIsImtpZCI6ImludmVudGVkIiwidHlwIjoiSldUIn0.eyJpc3MiOiJodHRwczovL3Rva2VuLmFjdGlvbnMuZ2l0aHVidX"
            + "NlcmNvbnRlbnQuY29tIiwiYXVkIjoiaHR0cHM6Ly9vdGhlci5leGFtcGxlIiwiZXhwIjoxODAwMDAwMzAwLCJyZXBvc2l0b3J5Ijoic3RhY2sv"
            + "LmdpdGh1YiIsInJlZiI6InJlZnMvaGVhZHMvbWFpbiIsIndvcmtmbG93X3JlZiI6InN0YWNrLy5naXRodWIvLmdpdGh1Yi93b3JrZmxvd3Mvc3"
            + "dlZXAtbGludXgueW1sQHJlZnMvaGVhZHMvbWFpbiIsImpvYl93b3JrZmxvd19yZWYiOiJzdGFjay8uZ2l0aHViLy5naXRodWIvd29ya2Zsb3dz"
            + "L3N3ZWVwLnltbEByZWZzL2hlYWRzL21haW4ifQ.kwLg8IZByCbuxQcuu-q49jnPDYgP1uFohZZ_rmWTwuhVYbtZ9qaar5jhYjUctlKzC9q7QPh"
            + "vd2BGm16VLm5aozEcPPXM019BvjtV02Ft2UaoZ2JRoj5TYmK3gMNmUpFWIHMEz6vA3Y9BmehkYCavtJbLurJfXyDinF5p30mUtc73QZEZyVsWD"
            + "P4uTvmfGD0GjFyLYcl_XAIeydqLi011uKgJMaQI8lBCxodl1ssCwMSlKD3IfAc5QyDq0Y5U6WvqVCsOSfwIFjnwsBScVwvzm8YWXf248uZ1zPN"
            + "5r2zoz6PAU5p8oPqMbBJ-GWv_wbzi27s-YngExexy4jObnUZrRQ"

        static let forged =
            "eyJhbGciOiJSUzI1NiIsImtpZCI6ImludmVudGVkIiwidHlwIjoiSldUIn0.eyJpc3MiOiJodHRwczovL3Rva2VuLmFjdGlvbnMuZ2l0aHVidX"
            + "NlcmNvbnRlbnQuY29tIiwiYXVkIjoiaHR0cHM6Ly9jZW5zdXMuZXhhbXBsZSIsImV4cCI6MTgwMDAwMDMwMCwicmVwb3NpdG9yeSI6InN0YWNr"
            + "Ly5naXRodWIiLCJyZWYiOiJyZWZzL2hlYWRzL21haW4iLCJ3b3JrZmxvd19yZWYiOiJzdGFjay8uZ2l0aHViLy5naXRodWIvd29ya2Zsb3dzL3"
            + "N3ZWVwLWxpbnV4LnltbEByZWZzL2hlYWRzL21haW4iLCJqb2Jfd29ya2Zsb3dfcmVmIjoic3RhY2svLmdpdGh1Yi8uZ2l0aHViL3dvcmtmbG93"
            + "cy9zd2VlcC55bWxAcmVmcy9oZWFkcy9tYWluIn0.DgGuvxAcXdo_sbmXm9HZYhfvZOg-o8pFX1l7EU2ADbydF-FN9nbze7l4aIFuIkWVE5O5QI"
            + "WYziFylUllPBocOgIu7FolSLCE0do9WzDGmWXpTCRZu8QuECJfOfIjQZuhzHF3-OcnUm7c425iXuw8XOEg07gTA08xm4vrnOf_WJgUuRaHtvl0"
            + "UjIexu_ZzPICA77Zpki7bsF9wtdzFQsFx3EhqKHXfh5Kfx73R3oj974hzcTQy5EKymZ8mgXFmQHt8QnwCb97Evpax9QTT3elw80oPyfHwpvXvf"
            + "gyvLWy0xY3-5g95NNwYdksTnk_pS9DOFMuNsK24lBIpEKlFuZmVQ"

        static let runner =
            "eyJhbGciOiJSUzI1NiIsImtpZCI6ImludmVudGVkIiwidHlwIjoiSldUIn0.eyJpc3MiOiJodHRwczovL3Rva2VuLmFjdGlvbnMuZ2l0aHVidX"
            + "NlcmNvbnRlbnQuY29tIiwiYXVkIjoiaHR0cHM6Ly9jZW5zdXMuZXhhbXBsZSIsImV4cCI6MTgwMDAwMDMwMCwicmVwb3NpdG9yeSI6InN0YWNr"
            + "L3J1bm5lciIsInJlZiI6InJlZnMvaGVhZHMvbWFpbiIsIndvcmtmbG93X3JlZiI6InN0YWNrL3J1bm5lci8uZ2l0aHViL3dvcmtmbG93cy9zd2"
            + "VlcC55bWxAcmVmcy9oZWFkcy9tYWluIiwiam9iX3dvcmtmbG93X3JlZiI6InN0YWNrL3J1bm5lci8uZ2l0aHViL3dvcmtmbG93cy9zd2VlcC55"
            + "bWxAcmVmcy9oZWFkcy9tYWluIn0.Jk1cdk3OdCN8AuQAF8UbML6rlqNIT_ajk6Fp5nlzBByktuJlJJhv8U4ikyertW93un4dMTwGrkGw70GrV2"
            + "tYBMNTSeV3Naw3DO1-_wtr2t5mYhlWZcN0KwaSvk2xAfGG7ydNgbN3QzkhpVIQ-2QDaM_dK_6LLMXhQgt1nhOFDUUhtEqeJTk5tRft_oHp8Ayd"
            + "k0AxanBxNOQqAoxHgwKO8rhil8CRSYo87G2knPUzoXkaBwKV2jACeTg_5ny6chuoT3kSx79n_YiYBYF76-rqjMafuvzG8QECbCYAPV44BjXxI1"
            + "gWDpRReSpWgnSCynLPasboOcfDAsNMUCMhwiJ91g"

        static let runnerWorkflow =
            "eyJhbGciOiJSUzI1NiIsImtpZCI6ImludmVudGVkIiwidHlwIjoiSldUIn0.eyJpc3MiOiJodHRwczovL3Rva2VuLmFjdGlvbnMuZ2l0aHVidX"
            + "NlcmNvbnRlbnQuY29tIiwiYXVkIjoiaHR0cHM6Ly9jZW5zdXMuZXhhbXBsZSIsImV4cCI6MTgwMDAwMDMwMCwicmVwb3NpdG9yeSI6InN0YWNr"
            + "L3J1bm5lciIsInJlZiI6InJlZnMvaGVhZHMvbWFpbiIsIndvcmtmbG93X3JlZiI6InN0YWNrL3J1bm5lci8uZ2l0aHViL3dvcmtmbG93cy9idW"
            + "lsZC55bWxAcmVmcy9oZWFkcy9tYWluIiwiam9iX3dvcmtmbG93X3JlZiI6InN0YWNrL3J1bm5lci8uZ2l0aHViL3dvcmtmbG93cy9idWlsZC55"
            + "bWxAcmVmcy9oZWFkcy9tYWluIn0.mOFQk_XPdsYEr3EGxY0djAoPP1l0TOwQVJQlYq_gxizJPqQdY-ozNYgH6A79T2wLO2GIz5zezEz-HJnduf"
            + "IS5gG5zW1Y8FQTelBRR20aVC0lch7APNuSwk3vVUIYfNMdYJFAe8EKt4Fv5jR7PINFGxb70yZi_SIZpm9JKM1kO44n9iXNzX5dMCTXxLzMmIDR"
            + "I6cwS195IMlM7NoCqoWEoH9-ue2VBW8vg8zeopyeYGVwSu6hZy7qWYulz2BM9ECrHlgVsZ1cbqo-CvAMIi3SMuAxDumhSPNWXMX9sRZAYJVS8p"
            + "p3luzl2QWBnJqULH-gVU-D--G4UcDg_062y2-67w"

        static let runnerBranch =
            "eyJhbGciOiJSUzI1NiIsImtpZCI6ImludmVudGVkIiwidHlwIjoiSldUIn0.eyJpc3MiOiJodHRwczovL3Rva2VuLmFjdGlvbnMuZ2l0aHVidX"
            + "NlcmNvbnRlbnQuY29tIiwiYXVkIjoiaHR0cHM6Ly9jZW5zdXMuZXhhbXBsZSIsImV4cCI6MTgwMDAwMDMwMCwicmVwb3NpdG9yeSI6InN0YWNr"
            + "L3J1bm5lciIsInJlZiI6InJlZnMvaGVhZHMvb3RoZXIiLCJ3b3JrZmxvd19yZWYiOiJzdGFjay9ydW5uZXIvLmdpdGh1Yi93b3JrZmxvd3Mvc3"
            + "dlZXAueW1sQHJlZnMvaGVhZHMvb3RoZXIiLCJqb2Jfd29ya2Zsb3dfcmVmIjoic3RhY2svcnVubmVyLy5naXRodWIvd29ya2Zsb3dzL3N3ZWVw"
            + "LnltbEByZWZzL2hlYWRzL290aGVyIn0.OcrFGfTWzYMuzGjAhzsxII6WPWBBA16a8Dr833ZBVONlUjK1Qgv6RwVPxMNxz_uRI6S5_g-ugdp0JC"
            + "Xx_CoU0nI-Tc9sCawyX7hiHe81qaksqc1FUThj96T46vLemSAXJyCzSkReQ2rNShPQClMIxISz1-LIk9FU3K3LvopeDRPeMMvq_p1arqoKz1CV"
            + "2WYl98GyzROQDCjdtZLTYGsWvZXjFs7MXiT2kvcuz-_9P69KjK_9VcaclcK8HoPxBES43tiaCbsQGrGlr8IQYUJ4nqpJ9z0oPjHowpJRGhPuNi"
            + "PVdDswh2cNir5sccKnkTKaoi5a7Lda9qYAwLr1eJGqag"
    }
#endif
