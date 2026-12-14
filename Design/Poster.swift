import SwiftUI

struct Poster: View {
    let studio: Bool
    var accent: Color { studio ? Color(red:0.56,green:0.88,blue:0.76) : Color(red:1,green:0.68,blue:0.48) }
    var body: some View {
        ZStack {
            Color(red:0.055, green:0.071, blue:0.095)
            RadialGradient(colors:[accent.opacity(0.30),.clear], center:UnitPoint(x:0.78,y:0.35), startRadius:0,endRadius:650)
            RadialGradient(colors:[Color.indigo.opacity(0.16),.clear],center:.bottomLeading,startRadius:0,endRadius:550)
            ForEach(0..<5) { index in
                Circle().stroke(accent.opacity(0.13),lineWidth:1)
                    .frame(width:CGFloat(660 + index*106)).offset(x:240,y:-80)
            }
            Circle().fill(accent).frame(width:10,height:10).offset(x:-220,y:-199)
            VStack(alignment:.leading,spacing:0) {
                HStack(spacing: 8) {
                    Image(nsImage:NSImage(contentsOfFile:"Design/Icon/Orbit.png")!).resizable().frame(width:72,height:72).padding(.trailing,8)
                    Text("Orbit").font(.system(size:52, weight:.bold, design:.rounded)).tracking(-2)
                }
                Spacer().frame(height:42)
                Text(studio ? "See where your" : "磁盘空间").font(.system(size:studio ? 47 : 58,weight:.semibold)).tracking(-1)
                Text(studio ? "storage goes." : "都去哪了？").font(.system(size:studio ? 49 : 58,weight:.bold)).tracking(-1).foregroundColor(accent)
            }.foregroundColor(.white).frame(width:410,alignment:.leading).offset(x:-368)
            ZStack(alignment:.topLeading) {
                Image(nsImage:NSImage(contentsOfFile:studio ? "Preview/A-Studio.png":"Preview/A-Copper.png")!)
                    .resizable().interpolation(.high).frame(width:728,height:504)
                HStack(spacing:5) {
                    ForEach([Color.red,.yellow,.green],id:\.self) { color in
                        Circle().fill(color).frame(width:8,height:8)
                    }
                }.padding(10)
            }
            .clipShape(RoundedRectangle(cornerRadius:16))
            .overlay(RoundedRectangle(cornerRadius:16).stroke(Color.white.opacity(0.21)))
            .shadow(color:Color.black.opacity(0.5),radius:24,y:20)
            .offset(x:218)
        }.frame(width:1280,height:640).clipped()
    }
}

@main struct Export {
    @MainActor static func main() throws {
        for studio in [false,true] {
            let renderer = ImageRenderer(content:Poster(studio:studio))
            let name = studio ? "Social" : "Banner"
            let png = NSBitmapImageRep(cgImage:renderer.cgImage!).representation(using:.png,properties:[:])!
            try png.write(to: URL(fileURLWithPath:"Preview/" + name + ".png"))
        }
    }
}
