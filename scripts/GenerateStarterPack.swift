// Original vector artwork and animation. No downloaded artwork, textures or video.
import AppKit
import AVFoundation
import CoreText

let destination = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "Resources/StarterPack")
try FileManager.default.createDirectory(at: destination, withIntermediateDirectories: true)
let width = 1920, height = 1080, frames = 180
let colors: [[String]] = [["10142d", "15243d", "ed6d98", "65dacc"], ["10182e", "192c49", "bc82ec", "6edbcf"], ["161529", "26364e", "efad80", "63d8db"]]
func color(_ hex: String, _ alpha: CGFloat = 1) -> CGColor {
    let n = UInt64(hex, radix: 16)!
    return CGColor(red: CGFloat((n >> 16) & 255)/255, green: CGFloat((n >> 8) & 255)/255, blue: CGFloat(n & 255)/255, alpha: alpha)
}
func rect(_ c: CGContext, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ hex: String, _ a: CGFloat = 1) {
    c.setFillColor(color(hex, a)); c.fill(CGRect(x: x, y: y, width: w, height: h))
}
func line(_ c: CGContext, _ x: CGFloat, _ y: CGFloat, _ x2: CGFloat, _ y2: CGFloat, _ hex: String, _ a: CGFloat = 1, _ thickness: CGFloat = 1) {
    c.setStrokeColor(color(hex, a)); c.setLineWidth(thickness); c.move(to: CGPoint(x:x,y:y)); c.addLine(to: CGPoint(x:x2,y:y2)); c.strokePath()
}
func text(_ c: CGContext, _ s: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ hex: String) {
    c.saveGState(); c.translateBy(x:x, y:y); c.scaleBy(x:1,y:-1)
    let attr = NSAttributedString(string:s, attributes:[.font:NSFont.systemFont(ofSize:size,weight:.medium),.foregroundColor:NSColor(cgColor: color(hex))!])
    c.textPosition = .zero; CTLineDraw(CTLineCreateWithAttributedString(attr),c); c.restoreGState()
}
func ellipse(_ c: CGContext, _ x:CGFloat, _ y:CGFloat, _ w:CGFloat, _ h:CGFloat, _ hex:String, _ a:CGFloat = 1) {
    c.setFillColor(color(hex,a)); c.fillEllipse(in:CGRect(x:x,y:y,width:w,height:h))
}
func background(_ c: CGContext, _ style: Int) {
    let p = colors[style]
    let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors:[color(p[0]),color(p[1])] as CFArray, locations:[0,1])!
    c.drawLinearGradient(g,start:CGPoint(x:480,y:0),end:CGPoint(x:480,y:540),options:[])
    // Distant, quiet skyline; deterministic pattern, with no moving camera.
    for i in 0..<24 {
        let x = CGFloat(i*43-20), h = CGFloat(70+(i*37)%170)
        rect(c,x,390-h,37,h,"101b30")
        for row in 0..<Int(h/12) { for column in 0..<3 where (i*11+row*7+column*3)%5<2 {
            rect(c,x+CGFloat(6+column*10),390-h+CGFloat(8+row*12),4,5,(i+row)%3==0 ? "efb68c":"679ba9",0.4)
        }}
    }
    rect(c,0,385,960,155,"111a2b")
    for i in 0..<14 { line(c,0,CGFloat(395+i*i),960,CGFloat(395+i*i),"667a92",0.11) }
    for i in 0..<10 { line(c,480,385,CGFloat(i*140-150),540,"667a92",0.09) }
    // Tokyo-inspired antenna / slender illuminated tower in the distance.
    line(c,744,135,714,386,"e39387",0.8,2);line(c,744,135,772,386,"e39387",0.8,2)
    for j in 0..<6 { let y=CGFloat(192+j*28);line(c,744-(y-135)/8,y,744+(y-135)/8,y,"e39387",0.6,1) }
    line(c,744,106,744,153,"c0bbc5",0.7,1)
    if style == 0 {
        // Corner kissaten, lanterns, and a tiny warm shop in a blue city.
        rect(c,76,92,388,320,"172133");rect(c,82,98,376,11,"28364d")
        rect(c,93,120,354,69,"121a2b");text(c,"夜  の  喫  茶",135,168,31,"f3b2bb")
        rect(c,92,205,358,190,"222334")
        rect(c,112,222,162,153,"a96f5d");rect(c,120,230,146,138,"efbc89")
        rect(c,286,222,144,153,"503b41");rect(c,295,232,126,136,"dcaa7c")
        for x in [120,168,216,295,357] { rect(c,CGFloat(x),232,5,136,"483545") }
        rect(c,120,291,301,5,"483545")
        rect(c,90,202,363,19,"63425a");rect(c,83,201,378,5,"bd738c")
        for i in 0..<9 { rect(c,94+CGFloat(i*40),207,19,12,"372b47") }
        rect(c,104,373,335,20,"553a43");rect(c,89,393,371,13,"263047")
        for x in [140,240,340] { rect(c,CGFloat(x),335,48,7,"463442");rect(c,CGFloat(x+22),342,4,34,"463442") }
        rect(c,455,115,55,173,"814f79");rect(c,461,121,43,161,"e490bd")
        text(c,"珈",469,162,25,"493450");text(c,"琲",469,198,25,"493450");text(c,"夜",469,238,25,"493450")
        for x in [127,405] { line(c,CGFloat(x),184,CGFloat(x),218,"eaa57b");ellipse(c,CGFloat(x-13),218,26,37,"d5736c");rect(c,CGFloat(x-9),229,18,12,"f3b384",0.7) }
        rect(c,524,318,70,96,"243a4d");rect(c,530,325,58,62,"6bd6d0",0.9)
        text(c,"24h",539,350,17,"163347");for j in 0..<3 { for i in 0..<4 { rect(c,535+CGFloat(i*12),360+CGFloat(j*7),6,3,"d8e3d0") } }
        line(c,32,65,32,416,"26384d",1,7);line(c,32,65,890,113,"435063",0.6,2)
        line(c,32,89,946,145,"435063",0.5,1)
        ellipse(c,72,389,24,37,"274b48");rect(c,77,413,17,16,"393342")
    } else if style == 1 {
        // Elevated local train and rows of little shop lights.
        rect(c,0,282,960,21,"33445b");rect(c,0,303,960,19,"121f35")
        for i in 0..<8 { rect(c,CGFloat(i*145+20),320,13,118,"17263c") }
        for i in 0..<6 {
            let x=CGFloat(i*164-16)
            rect(c,x,328,156,104,"1c2c43");rect(c,x+10,349,130,43,"4b5470")
            rect(c,x+12,352,126,33,i%2==0 ? "d795a7":"80bdb8",0.85)
            for k in 0..<5 { rect(c,x+19+CGFloat(k*25),359,12,17,"192a40",0.8) }
            rect(c,x+16,399,122,30,"354458");text(c,i%2==0 ? "夜  市":"COFFEE",x+31,419,14,"c5b8b3")
        }
        rect(c,42,170,286,76,"1e3b48");rect(c,48,177,274,62,"809b9f")
        rect(c,45,220,280,6,"e9ada4")
        for i in 0..<7 { rect(c,58+CGFloat(i*37),187,29,25,"e6bd94");rect(c,60+CGFloat(i*37),189,25,21,"374e61") }
        text(c,"夜行",267,216,12,"f2c0a4")
        line(c,0,252,960,252,"7a919e",0.45,2);line(c,92,98,92,283,"394b63",1,4)
        line(c,92,98,440,98,"394b63",1,2);line(c,0,138,960,138,"60738b",0.6)
        rect(c,600,190,144,45,"16494d");text(c,"MIDNIGHT",614,220,19,"9be0cf")
        rect(c,849,234,50,83,"69466e");text(c,"駅",854,274,30,"d7aecb")
    } else {
        // Warm apartment looking out over the night; coffee on the desk.
        rect(c,0,0,55,540,"242337");rect(c,55,0,840,33,"28263a")
        rect(c,55,33,25,380,"343344");rect(c,880,0,80,540,"292334")
        rect(c,71,404,817,18,"5d4651");rect(c,405,33,12,373,"383044")
        rect(c,71,190,809,9,"383044");rect(c,779,33,8,373,"383044")
        rect(c,0,438,960,102,"3b2c39");rect(c,0,435,960,10,"936452")
        // Curtain folds.
        for i in 0..<6 { rect(c,57+CGFloat(i*15),33,13,373,i%2==0 ? "51404f":"403849") }
        rect(c,539,430,151,15,"1d2836");rect(c,551,403,127,27,"cf9b7d");rect(c,558,408,113,13,"6f5a63")
        rect(c,279,416,109,12,"234452");rect(c,284,407,102,9,"daab8c");rect(c,286,398,96,9,"79587a")
        ellipse(c,422,425,75,16,"262c3b");rect(c,439,388,42,43,"e7b18e");ellipse(c,439,381,42,14,"efc6a6");ellipse(c,444,384,32,7,"634c4b")
        c.setStrokeColor(color("e7b18e"));c.setLineWidth(5);c.strokeEllipse(in:CGRect(x:474,y:395,width:19,height:20))
        line(c,813,332,813,435,"c79d7f",1,4);line(c,813,332,749,323,"c79d7f",1,4)
        c.setFillColor(color("e7b58d"));c.move(to:CGPoint(x:727,y:323));c.addLine(to:CGPoint(x:774,y:323));c.addLine(to:CGPoint(x:764,y:348));c.addLine(to:CGPoint(x:735,y:348));c.fillPath()
        rect(c,818,387,42,47,"54464c");for i in 0..<8 { line(c,839,392,807+CGFloat(i*9),350+CGFloat((i*13)%27),"467c70",0.9,4) }
    }
}
func animated(_ c: CGContext, _ style: Int, _ frame: Int) {
    let t=Double(frame)/Double(frames)*2*Double.pi
    let p=colors[style]
    // Light reflections shimmer locally, with integer-period motion for a seamless loop.
    if style != 2 {
        for i in 0..<45 {
            let x=CGFloat((i*71+53)%940), y=CGFloat(432+(i*19)%103)
            let pulse=CGFloat(0.08+0.05*sin(t+Double(i)))
            rect(c,x+CGFloat(sin(t+Double(i))*3),y,CGFloat(8+(i*7)%64),1.5,i%2==0 ? p[2]:p[3],pulse*2)
        }
    }
    for i in 0..<155 {
        let x=CGFloat((i*83+17)%1100)-60+CGFloat(sin(t))*3
        let y=CGFloat((i*59+frame*10)%600)-30
        if style==2 && (x<145 || x>880 || y>403) { continue }
        line(c,x,y,x-3,y+12,"a0c6df",style==2 ? 0.12:0.17,0.7)
    }
    if style==2 {
        for j in 0..<3 {
            let y=CGFloat(380-j*16)-CGFloat(sin(t+Double(j))*5)
            ellipse(c,448+CGFloat(sin(t+Double(j))*5),y,CGFloat(7+j*3),4,"e9c5b0",0.12)
        }
    }
    // Small lamp glints, never a pan or zoom.
    ellipse(c,style==0 ? 479:style==1 ? 670:749,style==0 ? 140:style==1 ? 208:335,5,5,p[3],CGFloat(0.18+0.15*sin(t)))
}

for style in 0..<3 {
    let slug=["midnight-kissaten","last-train-home","rain-at-the-window"][style]
    let url=destination.appendingPathComponent(slug+".mp4")
    try? FileManager.default.removeItem(at:url)
    let writer=try AVAssetWriter(outputURL:url,fileType:.mp4)
    let input=AVAssetWriterInput(mediaType:.video,outputSettings:[AVVideoCodecKey:AVVideoCodecType.h264,AVVideoWidthKey:width,AVVideoHeightKey:height,AVVideoCompressionPropertiesKey:[AVVideoAverageBitRateKey:2_000_000,AVVideoMaxKeyFrameIntervalKey:30]])
    let attrs:[String:Any]=[kCVPixelBufferPixelFormatTypeKey as String:kCVPixelFormatType_32ARGB,kCVPixelBufferWidthKey as String:width,kCVPixelBufferHeightKey as String:height,kCVPixelBufferCGImageCompatibilityKey as String:true,kCVPixelBufferCGBitmapContextCompatibilityKey as String:true]
    let adaptor=AVAssetWriterInputPixelBufferAdaptor(assetWriterInput:input,sourcePixelBufferAttributes:attrs)
    writer.add(input);guard writer.startWriting() else { fatalError("Writer failed: \(String(describing:writer.error))") };writer.startSession(atSourceTime:.zero)
    // Cache the complete original scene; animate only rain, glints, steam and reflections.
    let base=CGContext(data:nil,width:width,height:height,bitsPerComponent:8,bytesPerRow:width*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
    base.scaleBy(x:2,y:2);base.translateBy(x:0,y:540);base.scaleBy(x:1,y:-1);background(base,style)
    let image=base.makeImage()!
    for frame in 0..<frames {
        while !input.isReadyForMoreMediaData { Thread.sleep(forTimeInterval:0.002) }
        autoreleasepool {
            var buffer:CVPixelBuffer?;CVPixelBufferPoolCreatePixelBuffer(nil,adaptor.pixelBufferPool!,&buffer)
            let b=buffer!;CVPixelBufferLockBaseAddress(b,[])
            let context=CGContext(data:CVPixelBufferGetBaseAddress(b),width:width,height:height,bitsPerComponent:8,bytesPerRow:CVPixelBufferGetBytesPerRow(b),space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.noneSkipFirst.rawValue)!
            context.draw(image,in:CGRect(x:0,y:0,width:width,height:height))
            context.scaleBy(x:2,y:2);context.translateBy(x:0,y:540);context.scaleBy(x:1,y:-1)
            animated(context,style,frame)
            if frame==0 {
                let png=NSBitmapImageRep(cgImage:context.makeImage()!).representation(using:.png,properties:[:])!
                try! png.write(to:destination.appendingPathComponent(slug+".png"))
            }
            CVPixelBufferUnlockBaseAddress(b,[])
            guard adaptor.append(b,withPresentationTime:CMTime(value:Int64(frame),timescale:30)) else { fatalError("Frame failed") }
        }
    }
    input.markAsFinished();let done=DispatchSemaphore(value:0);writer.finishWriting { done.signal() };done.wait()
    guard writer.status == .completed else { fatalError("Export failed: \(String(describing:writer.error))") }
    print("Rendered \(slug): \(frames) original frames, 1080p")
}
// Original app icon: moon and neon skyline.
let iconRoot=destination.deletingLastPathComponent().appendingPathComponent("Assets.xcassets/AppIcon.appiconset")
try FileManager.default.createDirectory(at:iconRoot,withIntermediateDirectories:true)
var entries:[[String:Any]]=[]
for size in [16,32,128,256,512] { for scale in [1,2] {
    let n=size*scale,c=CGContext(data:nil,width:n,height:n,bitsPerComponent:8,bytesPerRow:n*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.scaleBy(x:CGFloat(n)/512,y:CGFloat(n)/512)
    let path=CGPath(roundedRect:CGRect(x:0,y:0,width:512,height:512),cornerWidth:112,cornerHeight:112,transform:nil)
    c.addPath(path);c.clip();rect(c,0,0,512,512,"10182e")
    ellipse(c,170,204,182,182,"85e1d3");ellipse(c,218,233,164,164,"10182e")
    for (i,h) in [110,172,132,203,145,104].enumerated() { let x=CGFloat(65+i*64);rect(c,x,62,45,CGFloat(h),i%2==0 ? "293650":"34324f");for j in 0..<h/19 {rect(c,x+9,CGFloat(73+j*19),6,6,j%2==0 ? "e79ab5":"80c9cf")} }
    let file="icon_\(size)x\(size)\(scale==2 ? "@2x":"").png"
    try NSBitmapImageRep(cgImage:c.makeImage()!).representation(using:.png,properties:[:])!.write(to:iconRoot.appendingPathComponent(file))
    entries.append(["filename":file,"idiom":"mac","scale":"\(scale)x","size":"\(size)x\(size)"])
}}
try JSONSerialization.data(withJSONObject:["images":entries,"info":["author":"xcode","version":1]],options:.prettyPrinted).write(to:iconRoot.appendingPathComponent("Contents.json"))
