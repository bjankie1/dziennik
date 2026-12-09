const { describe, it } = require("node:test");
const assert = require("node:assert");
const { parseAttendanceHtml, computeGatewayAttendanceStats } = require("../src/librus_client");

describe("Attendance Parsing & Reconciliation", () => {
  function reconcileAttendanceWithJustifications(records, stats, justList) {
    if (!Array.isArray(justList) || justList.length === 0) return;
    records.forEach(rec => {
      for (const just of justList) {
        const statusLower = (just.status || "").toLowerCase();
        const isApproved = statusLower.includes("uspr") || statusLower.includes("zaakcept");
        const isPending = statusLower.includes("oczekuj") || statusLower.includes("przesłan") || statusLower.includes("nowe");
        const period = just.period || "";

        if (rec.date && period.includes(rec.date)) {
          const mentionsLesson = /lekcj/i.test(period);
          const lessonRegex = new RegExp(`\\b${rec.lessonNumber}\\b`);
          if (!mentionsLesson || lessonRegex.test(period)) {
            if (isApproved) {
              if (rec.type === "unexcused") {
                rec.type = "excused";
                if (stats) {
                  stats.absenceCount = Math.max(0, (stats.absenceCount || 1) - 1);
                  stats.excusedCount = (stats.excusedCount || 0) + 1;
                }
              }
              rec.justificationStatus = "approved";
              rec.justificationReason = just.content || "e-Usprawiedliwienie zaakceptowane";
            } else if (isPending) {
              rec.justificationStatus = "requested";
              rec.justificationReason = just.content || "e-Usprawiedliwienie w trakcie weryfikacji";
            }
            break;
          }
        }
      }
    });
  }

  it("should correctly classify 'nieobecność uspr.' with unb symbol as excused without fake 142 baseline", () => {
    const html = `
      <table class="decorated">
        <tr class="line0">
          <td>2026-09-01 (wt.)</td>
          <td></td>
          <td>
            <a title="Rodzaj: nieobecność uspr.<br>Data: 2026-09-01 (wt.)<br>Lekcja: Zajęcia z wychowawcą<br>Godzina lekcyjna: 2<br>Usprawiedliwienie dodane za pomocą modułu e-Usprawiedliwienia">unb</a>
          </td>
        </tr>
      </table>
    `;
    const res = parseAttendanceHtml(html);
    assert.strictEqual(res.records.length, 1);
    assert.strictEqual(res.records[0].type, "excused");
    assert.strictEqual(res.records[0].lessonNumber, 2);
    assert.strictEqual(res.records[0].symbol, "unb");
    assert.strictEqual(res.stats.presenceCount, 0);
    assert.strictEqual(res.stats.excusedCount, 1);
    assert.strictEqual(res.stats.absenceCount, 0);
    assert.strictEqual(res.stats.exemptedCount, 0);
  });

  it("should classify 'zwolnienie' (zw) as exempted and exclude it from attendance penalty", () => {
    const html = `
      <table class="decorated">
        <tr class="line1">
          <td>2026-09-18 (pt.)</td>
          <td>
            <a title="Rodzaj: obecność<br>Lekcja: Matematyka<br>Godzina lekcyjna: 1">ob</a>
          </td>
          <td>
            <a title="Rodzaj: zwolnienie<br>Data: 2026-09-18 (pt.)<br>Lekcja: Zajęcia z wychowawcą<br>Godzina lekcyjna: 2">zw</a>
          </td>
        </tr>
      </table>
    `;
    const res = parseAttendanceHtml(html);
    assert.strictEqual(res.records.length, 2);
    assert.strictEqual(res.records[1].type, "exempted");
    assert.strictEqual(res.records[1].lessonNumber, 2);
    assert.strictEqual(res.stats.presenceCount, 1);
    assert.strictEqual(res.stats.exemptedCount, 1);
    assert.strictEqual(res.stats.excusedCount, 0);
    assert.strictEqual(res.stats.absenceCount, 0);
    assert.strictEqual(res.stats.percentage, 100.0);
  });

  it("should count lates (sp, su) as present in attendance percentage", () => {
    const html = `
      <table class="decorated">
        <tr class="line0">
          <td>2026-09-01 (wt.)</td>
          <td><a title="Rodzaj: obecność<br>Lekcja: Fizyka<br>Godzina lekcyjna: 1">ob</a></td>
          <td><a title="Rodzaj: spóźnienie<br>Lekcja: Matematyka<br>Godzina lekcyjna: 2">sp</a></td>
          <td><a title="Rodzaj: spóźnienie usprawiedliwione<br>Lekcja: Polski<br>Godzina lekcyjna: 3">su</a></td>
          <td><a title="Rodzaj: nieobecność<br>Lekcja: Historia<br>Godzina lekcyjna: 4">nb</a></td>
        </tr>
      </table>
    `;
    const res = parseAttendanceHtml(html);
    assert.strictEqual(res.stats.presenceCount, 1);
    assert.strictEqual(res.stats.lateCount, 2);
    assert.strictEqual(res.stats.absenceCount, 1);
    // (1 presence + 2 lates) / 4 total = 75.0%
    assert.strictEqual(res.stats.percentage, 75.0);
  });

  it("should parse Librus summary table (Razem row with Polish comma decimal and presence count)", () => {
    const html = `
      <table class="decorated">
        <tr class="line0">
          <td>2026-09-01 (wt.)</td>
          <td>
            <a title="Rodzaj: nieobecność<br>Data: 2026-09-01 (wt.)<br>Lekcja: Matematyka<br>Godzina lekcyjna: 3">nb</a>
          </td>
        </tr>
      </table>
      <table class="decorated center">
        <thead>
          <tr>
            <th>Okres</th>
            <th>ob</th>
            <th>nb</th>
            <th>u</th>
            <th>sp</th>
            <th>zw</th>
            <th>Frekwencja</th>
          </tr>
        </thead>
        <tbody>
          <tr class="line0">
            <td>Okres 1</td>
            <td>180</td>
            <td>4</td>
            <td>6</td>
            <td>2</td>
            <td>3</td>
            <td>94,79%</td>
          </tr>
          <tr class="line1">
            <td>Razem</td>
            <td>310</td>
            <td>8</td>
            <td>12</td>
            <td>5</td>
            <td>4</td>
            <td>94,03%</td>
          </tr>
        </tbody>
      </table>
    `;
    const res = parseAttendanceHtml(html);
    assert.strictEqual(res.records.length, 1);
    assert.strictEqual(res.stats.presenceCount, 310);
    assert.strictEqual(res.stats.officialPercentage, 94.0);
    assert.strictEqual(res.stats.percentage, 94.0);
  });

  it("should parse inline Frekwencja percentage when no structured summary table is present", () => {
    const html = `
      <div class="container-background">
        <p>Podsumowanie: Frekwencja: 87,6%</p>
      </div>
    `;
    const res = parseAttendanceHtml(html);
    assert.strictEqual(res.stats.presenceCount, 0);
    assert.strictEqual(res.stats.officialPercentage, 87.6);
    assert.strictEqual(res.stats.percentage, 87.6);
  });

  it("should return null percentage when HTML has no attendance data at all", () => {
    const res = parseAttendanceHtml("<html><body></body></html>");
    assert.strictEqual(res.records.length, 0);
    assert.strictEqual(res.stats.presenceCount, 0);
    assert.strictEqual(res.stats.percentage, null);
    assert.strictEqual(res.stats.officialPercentage, null);
  });

  it("should reconcile unexcused record with approved e-Usprawiedliwienie", () => {
    const records = [
      { id: "att_1", date: "2026-09-01", lessonNumber: 2, type: "unexcused" },
      { id: "att_2", date: "2026-09-05", lessonNumber: 1, type: "unexcused" }
    ];
    const stats = { absenceCount: 2, excusedCount: 0 };
    const justList = [
      {
        period: "2026-09-01, lekcja: 2",
        status: "usprawiedliwione (Sobota Łukasz)",
        content: "Wizyta lekarska"
      }
    ];

    reconcileAttendanceWithJustifications(records, stats, justList);

    assert.strictEqual(records[0].type, "excused");
    assert.strictEqual(records[0].justificationStatus, "approved");
    assert.strictEqual(records[0].justificationReason, "Wizyta lekarska");
    assert.strictEqual(stats.absenceCount, 1);
    assert.strictEqual(stats.excusedCount, 1);

    assert.strictEqual(records[1].type, "unexcused");
    assert.strictEqual(records[1].justificationStatus, undefined);
  });

  it("should NOT compute bogus ~2.8% when HTML only lists absences/lates with presenceCount=0", () => {
    const html = `
      <table class="decorated">
        <tr class="line0">
          <td>2026-09-01 (wt.)</td>
          <td><a title="Rodzaj: spóźnienie<br>Lekcja: Matematyka<br>Godzina lekcyjna: 1">sp</a></td>
          <td><a title="Rodzaj: nieobecność<br>Lekcja: Polski<br>Godzina lekcyjna: 2">nb</a></td>
          <td><a title="Rodzaj: nieobecność uspr.<br>Lekcja: Historia<br>Godzina lekcyjna: 3">u</a></td>
        </tr>
      </table>
    `;
    const res = parseAttendanceHtml(html);
    assert.strictEqual(res.stats.presenceCount, 0);
    assert.strictEqual(res.stats.lateCount, 1);
    assert.strictEqual(res.stats.absenceCount, 1);
    assert.strictEqual(res.stats.excusedCount, 1);
    assert.strictEqual(res.stats.percentage, null);
  });

  it("should compute accurate stats from Librus Gateway API Attendances + Types", () => {
    const types = [
      { Id: 100, Name: "Obecność", Short: "ob", IsPresenceKind: true },
      { Id: 1, Name: "Nieobecność", Short: "nb", IsPresenceKind: false },
      { Id: 2, Name: "Spóźnienie", Short: "sp", IsPresenceKind: true },
      { Id: 3, Name: "Nieobecność uspr.", Short: "u", IsPresenceKind: false },
      { Id: 4, Name: "Zwolnienie", Short: "zw", IsPresenceKind: false },
      { Id: 1266, Name: "Wycieczka", Short: "wy", IsPresenceKind: true }
    ];
    const attendances = [
      ...Array.from({ length: 85 }, () => ({ Type: { Id: 100 } })),
      ...Array.from({ length: 3 }, () => ({ Type: { Id: 1266 } })),
      ...Array.from({ length: 2 }, () => ({ Type: { Id: 2 } })),
      ...Array.from({ length: 4 }, () => ({ Type: { Id: 1 } })),
      ...Array.from({ length: 6 }, () => ({ Type: { Id: 3 } })),
      ...Array.from({ length: 5 }, () => ({ Type: { Id: 4 } }))
    ];

    const stats = computeGatewayAttendanceStats(attendances, types);
    // presenceCount = 85 ob + 3 wy = 88, lateCount = 2, absenceCount = 4, excusedCount = 6, exemptedCount = 5
    // totalCountable = 88 + 2 + 4 + 6 = 100 (exempted excluded)
    // percentage = (88 + 2) / 100 = 90.0%
    assert.strictEqual(stats.presenceCount, 88);
    assert.strictEqual(stats.lateCount, 2);
    assert.strictEqual(stats.absenceCount, 4);
    assert.strictEqual(stats.excusedCount, 6);
    assert.strictEqual(stats.exemptedCount, 5);
    assert.strictEqual(stats.percentage, 90.0);
  });
});
