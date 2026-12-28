import SwiftUI

// MARK: - Liga

struct CharRow: Identifiable {
    let id: String
    let name: String
    let xp: Int
    let me: Bool
}

@MainActor
struct LeagueScreen: View {
    @EnvironmentObject var progress: Progress

    private let chars: [(String, String)] = [
        ("mujer-rubia", "La rubia"),
        ("mujer-lavanda", "La lavanda"),
        ("mujer-coral", "La coral"),
        ("mujer-turquesa", "La turquesa"),
        ("hombre-morado", "El morado"),
        ("hombre-mostaza", "El mostaza"),
        ("senor-bigote", "Señor Bigote"),
        ("nino-azul", "El niño azul"),
        ("perro", "El perro"),
        ("mapache", "El mapache"),
    ]

    private func hashSeed(_ s: String) -> UInt32 {
        var h: UInt32 = 0
        for c in s.unicodeScalars {
            h = (h &* 31 &+ UInt32(c.value)) & 0xFFFFFFFF
        }
        return h
    }

    private func weekKey() -> String {
        var cal = Calendar(identifier: .iso8601)
        cal.firstWeekday = 2
        let d = Date()
        let monday = cal.dateInterval(of: .weekOfYear, for: d)?.start ?? d
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: monday)
    }

    private var rows: [CharRow] {
        let wk = weekKey()
        let dow = (Calendar.current.component(.weekday, from: Date()) + 5) % 7
        var out: [CharRow] = chars.map { id, name in
            let seed = hashSeed("\(wk)-\(id)")
            let pace = 14 + Int(seed % 34)
            let xp = Int((Double(pace) * (Double(dow) + 0.4)).rounded()) + Int(seed % 40)
            return CharRow(id: id, name: name, xp: xp, me: false)
        }
        out.append(CharRow(id: "me", name: "Tú (con Wylson)", xp: progress.weekXp, me: true))
        out.sort { $0.xp > $1.xp }
        return out
    }

    private var myRank: Int {
        (rows.firstIndex { $0.me } ?? 0) + 1
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 16) {
                    WylImg(name: "trofeo", size: 72)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(progress.leagueName)
                            .font(F.baloo(25.6, 700))
                            .foregroundStyle(D.ink)
                        Text("Vas el nº \(myRank) de \(rows.count) esta semana. Los 3 primeros ascienden de liga.")
                            .font(F.nunito(15.2, 800))
                            .foregroundStyle(D.muted)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.top, 3)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.bottom, 8)

                Text("Clasificación local con los personajes de WyLingo en este dispositivo: suma XP en tus lecciones para subir puestos hasta el domingo.")
                    .font(F.nunito(13.6, 700))
                    .foregroundStyle(D.muted)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.bottom, 16)

                VStack(spacing: 0) {
                    ForEach(Array(rows.enumerated()), id: \.element.id) { i, row in
                        if i == 3 || i == rows.count - 3 {
                            Rectangle()
                                .fill(D.line)
                                .frame(height: 2)
                                .padding(.vertical, 8)
                        }
                        rowView(row, i, rows.count)
                    }
                }
                .padding(10)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(D.surface)
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .strokeBorder(D.line, lineWidth: 2)
                        )
                        .shadow(color: D.surface2, radius: 0, x: 0, y: 3)
                )
            }
            .padding(.horizontal, 14)
            .padding(.top, 6)
            .padding(.bottom, 28)
        }
        .background(D.bg)
    }

    private func rowView(_ row: CharRow, _ i: Int, _ total: Int) -> some View {
        HStack(spacing: 10) {
            Text("\(i + 1)")
                .font(F.baloo(17.6, 800))
                .foregroundStyle(D.muted)
                .frame(width: 30)
            if row.me {
                WylImg(name: "saludo", size: 50)
            } else {
                WylImg(name: "\(row.id)-01-saludo-finished", size: 50, folder: "personajes/\(row.id)")
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(row.name)
                    .font(F.nunito(16.32, 700))
                    .foregroundStyle(D.ink)
                if i < 3 {
                    zonePill("Ascenso", up: true)
                } else if i >= total - 3 {
                    zonePill("Descenso", up: false)
                }
            }
            Spacer(minLength: 0)
            Text("\(row.xp) XP")
                .font(F.nunito(16.32, 900))
                .foregroundStyle(row.me ? D.amberText : D.muted)
        }
        .padding(.vertical, 9)
        .padding(.horizontal, 10)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(row.me ? D.yellowSoft : .clear)
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(row.me ? D.yellow : .clear, lineWidth: 2)
                )
        )
    }

    private func zonePill(_ t: String, up: Bool) -> some View {
        Text(t.uppercased())
            .font(F.nunito(11.52, 900))
            .tracking(0.06 * 11.52)
            .foregroundStyle(up ? D.greenDark : D.coralDark)
            .padding(.vertical, 3)
            .padding(.horizontal, 8)
            .background(Capsule().fill(up ? D.greenSoft : D.redSoft))
    }
}

// MARK: - Tienda

@MainActor
struct ShopScreen: View {
    @EnvironmentObject var progress: Progress

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 16) {
                    WylImg(name: "mapache-01-saludo-finished", size: 110, folder: "personajes/mapache")
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Tienda")
                            .font(F.baloo(27.2, 700))
                            .foregroundStyle(D.ink)
                        Text("«Gasta tus gemas, que brillan más en tu racha que en mi bolsillo.»")
                            .font(F.nunito(14.4, 700))
                            .foregroundStyle(D.muted)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.top, 4)
                        HStack(spacing: 7) {
                            Ico(name: "gem", size: 20, color: D.ink)
                            Text("\(progress.gems) gemas").font(F.nunito(15, 900)).foregroundStyle(D.ink)
                        }
                        .padding(.vertical, 7)
                        .padding(.horizontal, 14)
                        .background(
                            Capsule()
                                .fill(D.yellowSoft)
                                .overlay(Capsule().strokeBorder(D.yellow, lineWidth: 2))
                        )
                        .padding(.top, 8)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.bottom, 20)

                item(title: "Cofre diario",
                     text: "Gratis hoy: gemas, corazones o una congelación de racha.",
                     img: "mapache-02-celebracion-finished", folder: "personajes/mapache",
                     button: "Abrir gratis", price: nil, free: true) {}

                item(title: "Recargar corazones",
                     text: "Vuelve a 5 corazones al instante. Ahora tienes \(progress.hearts).",
                     icon: "heart", button: "10", price: 10) {
                    progress.refillHearts()
                }

                item(title: "Congelar racha",
                     text: "Si un día no practicas, tu racha no se rompe. Tienes \(progress.freeze) de 2.",
                     icon: "snow", button: "20", price: 20) {
                    if progress.gems >= 20 && progress.freeze < 2 {
                        progress.gems -= 20
                        progress.freeze += 1
                        progress.save()
                    }
                }

                item(title: "Doble XP · 30 min",
                     text: "Todo el XP que ganes vale el doble durante 30 minutos.",
                     icon: "bolt", button: "25", price: 25) {
                    if progress.gems >= 25 {
                        progress.gems -= 25
                        progress.boostUntil = Date().timeIntervalSince1970 + 1800
                        progress.save()
                    }
                }

                item(title: "Cofre sorpresa del perro",
                     text: "El perro esconde algo: gemas, corazones o una congelación. Tú verás.",
                     img: "perro-02-celebracion-finished", folder: "personajes/perro",
                     button: "15", price: 15) {
                    if progress.gems >= 15 {
                        progress.gems -= 15
                        let roll = Int.random(in: 0..<3)
                        if roll == 0 { progress.hearts = 5 }
                        else if roll == 1 && progress.freeze < 2 { progress.freeze += 1 }
                        else { progress.gems += Int.random(in: 5...20) }
                        progress.save()
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 6)
            .padding(.bottom, 28)
        }
        .background(D.bg)
    }

    private func item(title: String, text: String, img: String? = nil, folder: String = "",
                      icon: String? = nil, button: String, price: Int?, free: Bool = false,
                      action: @escaping () -> Void) -> some View {
        HStack(spacing: 12) {
            if let img {
                WylImg(name: img, size: 52, folder: folder)
            } else if let icon {
                ZStack {
                    RoundedRectangle(cornerRadius: 16, style: .continuous).fill(D.yellowSoft)
                    Ico(name: icon, size: 34, color: D.amberText)
                }
                .frame(width: 52, height: 52)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(F.nunito(16.8, 700)).foregroundStyle(D.ink)
                Text(text)
                    .font(F.nunito(14.4, 700))
                    .foregroundStyle(D.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Button(action: action) {
                HStack(spacing: 7) {
                    if let price {
                        Ico(name: "gem", size: 20, color: D.ink)
                        Text("\(price)").font(F.nunito(15, 900)).foregroundStyle(D.ink)
                    } else {
                        Text(button).font(F.nunito(15, 900)).foregroundStyle(D.ink)
                    }
                }
                .padding(.vertical, 10)
                .padding(.horizontal, 12)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(free ? D.yellow : D.surface)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(free ? D.yellow : D.line, lineWidth: 2)
                        )
                        .shadow(color: free ? D.yellowDark : D.line, radius: 0, x: 0, y: 4)
                )
            }
            .buttonStyle(.plain)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(D.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(D.line, lineWidth: 2)
                )
        )
        .padding(.bottom, 12)
    }
}
