package main

import "fmt"
import "os"
import "log"
import "image"
import "image/png"
import "image/color"

func main() {
	fmt.Println("Hello, world.")
	f, err := os.Open("HeathJoker.png")
	if err != nil {
		log.Fatal(err)
	}
	defer f.Close()

	img, _, err := image.Decode(f)
	if err != nil {
		log.Fatal(err)
	}
	bounds := img.Bounds()
	width := bounds.Dx()
	height := bounds.Dy()
	log.Print(width)
	log.Print(height)
	rect := image.Rect(0,0,width,height)
	greyImg := image.NewGray(rect)

	for y := 0; y < height; y++ {
		for x := 0; x < width; x++ {
			r, g, b, _ := img.At(x, y).RGBA()
			// Scale 16-bit to 8-bit
			rr, gg, bb := uint8(r>>8), uint8(g>>8), uint8(b>>8)
			grey := uint8(0.299*float64(rr) + 0.587*float64(gg) + 0.114*float64(bb))
			greyImg.Set(x, y, color.Gray{Y: grey})
		}
	}
	f2, err := os.Create("greyHeathJoker.png")
	if err != nil {
		log.Fatal(err)
	}
	defer f2.Close()
	err2 := png.Encode(f2, greyImg)
	if err2 != nil {
		log.Fatal()
	}
}
