# Luciole thumbnailer for .docx files without an embedded preview.
#
# OnlyOffice-saved .docx files carry no docProps/thumbnail, so libgsf and
# similar thumbnailers have nothing to extract. Render the first page's text
# with Pillow instead so the grid shows a readable document preview.
{
  dejavu_fonts,
  python3Packages,
  symlinkJoin,
  writeTextFile,
}: let
  python = python3Packages.python.withPackages (ps: [ps.pillow]);
  script = writeTextFile {
    name = "luciole-docx-thumbnail";
    destination = "/bin/luciole-docx-thumbnail";
    executable = true;
    text = ''
      #!${python}/bin/python3
      import html
      import re
      import sys
      import zipfile

      from PIL import Image, ImageDraw, ImageFont

      FONT = "${dejavu_fonts}/share/fonts/truetype/DejaVuSans.ttf"
      FONT_BOLD = "${dejavu_fonts}/share/fonts/truetype/DejaVuSans-Bold.ttf"


      def paragraphs(path):
          try:
              with zipfile.ZipFile(path) as archive:
                  xml = archive.read("word/document.xml").decode("utf-8", "ignore")
          except (OSError, KeyError, zipfile.BadZipFile):
              return []
          lines = []
          for block in re.findall(r"<w:p(?:\s[^>]*)?>.*?</w:p>", xml, re.S):
              pieces = []
              for token in re.finditer(
                  r"<w:t(?:\s[^>]*)?>(.*?)</w:t>|<w:tab\s*/>|<w:br\s*/>", block, re.S
              ):
                  value = token.group(1)
                  pieces.append(html.unescape(value) if value is not None else " ")
              text = re.sub(r"\s+", " ", "".join(pieces)).strip()
              if text:
                  lines.append(text)
          return lines


      def wrap(draw, text, font, width):
          lines = []
          line = ""
          for word in text.split():
              candidate = f"{line} {word}".strip()
              if not line or draw.textlength(candidate, font=font) <= width:
                  line = candidate
              else:
                  lines.append(line)
                  line = word
          if line:
              lines.append(line)
          return lines


      def main():
          if len(sys.argv) != 4:
              return 2
          source, target, side = sys.argv[1], sys.argv[2], max(32, int(sys.argv[3]))
          text = paragraphs(source)
          if not text:
              return 1
          scale = 2
          width = round(side / 1.4142)
          height = side
          canvas_w, canvas_h = width * scale, height * scale
          page = Image.new("RGBA", (canvas_w, canvas_h), "#fbfafd")
          draw = ImageDraw.Draw(page)
          draw.rectangle((0, 0, canvas_w - 1, canvas_h - 1), outline="#d7d4de", width=scale)
          margin = round(canvas_w * 0.1)
          title_font = ImageFont.truetype(FONT_BOLD, round(canvas_h * 0.06))
          body_font = ImageFont.truetype(FONT, round(canvas_h * 0.036))
          y = margin
          for line in wrap(draw, text[0], title_font, canvas_w - 2 * margin)[:2]:
              draw.text((margin, y), line, font=title_font, fill="#1c1b20")
              y += round(canvas_h * 0.075)
          y += round(canvas_h * 0.01)
          draw.line((margin, y, canvas_w - margin, y), fill="#cbc7d2", width=scale)
          y += round(canvas_h * 0.025)
          line_height = round(canvas_h * 0.045)
          for paragraph in text[1:]:
              if y + line_height > canvas_h - margin:
                  break
              for line in wrap(draw, paragraph, body_font, canvas_w - 2 * margin):
                  if y + line_height > canvas_h - margin:
                      break
                  draw.text((margin, y), line, font=body_font, fill="#3a3742")
                  y += line_height
              y += round(canvas_h * 0.008)
          page.resize((width, height), Image.LANCZOS).save(target, "PNG")
          return 0


      if __name__ == "__main__":
          sys.exit(main())
    '';
  };
in
  symlinkJoin {
    name = "luciole-docx-thumbnailer";
    paths = [script];
    postBuild = ''
      mkdir -p "$out/share/thumbnailers"
      cat > "$out/share/thumbnailers/luciole-docx.thumbnailer" <<EOF
      [Thumbnailer Entry]
      TryExec=$out/bin/luciole-docx-thumbnail
      Exec=$out/bin/luciole-docx-thumbnail %i %o %s
      MimeType=application/vnd.openxmlformats-officedocument.wordprocessingml.document;
      EOF
    '';
  }
