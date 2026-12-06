import Foundation

public enum Builtin {
    public static let rep = "REI / Sungrow (Eagle Rise) on-site representative"

    public static func template() -> Template {
        func q(_ id: String, _ t: String, _ ty: String = "yn") -> Question { Question(uid: id, t: t, type: ty) }
        return Template(
            id: "builtin-bv",
            name: "BV Inverter Lead Remediation/Tenting",
            project: "Sequoia I",
            title: "BV Inverter Lead Remediation/Tenting",
            weather: true,
            info: [
                InfoField(k: "Location", v: "PV Array"), InfoField(k: "Form date"), InfoField(k: "Template", v: "BV Inverter Lead Remediation/Tenting"),
                InfoField(k: "Description"), InfoField(k: "Due date"), InfoField(k: "Created by"), InfoField(k: "Status", v: "In progress"),
                InfoField(k: "Last update"), InfoField(k: "Last updated by"),
                InfoField(k: "Included references", v: "Assets | Files | Forms | Issues | Photos | File Packages | Sheets | Submittals | RFIs | PCOs | Schedule Activities"),
            ],
            sections: [
                Section(title: "Safety", sub: "Safety", items: [
                    q("1.1", "Verify that the inspection area is safe."),
                    q("1.2", "Verify that JHA has been completed, and that it accurately reflects the hazards and controls of the work being performed."),
                ]),
                Section(title: "Inverter Lead Remediation", sub: "",
                        warn: "**QUESTION FOR ROMAN - SHOULD WE HAVE BOTH A PRE AND POST LEAD REMED INSP? (OR AT LEAST A PRE AND POST SECTION?) (IE-OIL/COVER - ARE WE OBSERVING THESE ACTIVITIES?",
                        items: [
                    q("2.1", "Confirm LOTO and Zero Voltage to skid with \(rep)."),
                    q("2.2", "Has nitrogen pressure been released per \(rep)?"),
                    q("2.3", "Has oil been drained to a proper working level per \(rep)?"),
                    q("2.4", "Has transformer cover been removed safely per \(rep)?"),
                    q("2.5", "Have internal repairs been confirmed by \(rep)?"),
                    q("2.6", "Has transformer cover been bolted and torqued to specifications and in sequence per \(rep)?"),
                    q("2.7", "Has transformer oil been properly replaced per \(rep)?"),
                    q("2.8", "Have testing #1 results been submitted to the Enbridge SharePoint?"),
                    q("2.9", "Have testing #2 results been submitted to the Enbridge SharePoint?"),
                    q("2.10", "Have testing #3 results been submitted to the Enbridge SharePoint?"),
                    q("2.11", "Have testing #3 results been submitted to the Enbridge SharePoint?"),
                    q("2.12", "Are there any issues or concerns?", "text"),
                ]),
            ])
    }
}
