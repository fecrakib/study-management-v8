import { Editor, Node } from '@tiptap/core';
import StarterKit from '@tiptap/starter-kit';
import Table from '@tiptap/extension-table';
import TableRow from '@tiptap/extension-table-row';
import TableCell from '@tiptap/extension-table-cell';
import TableHeader from '@tiptap/extension-table-header';
import Image from '@tiptap/extension-image';
import Underline from '@tiptap/extension-underline';
import TextStyle from '@tiptap/extension-text-style';
import Color from '@tiptap/extension-color';
import Highlight from '@tiptap/extension-highlight';
import TextAlign from '@tiptap/extension-text-align';
import Link from '@tiptap/extension-link';
import katex from 'katex';

// Math node. Also recognises KaTeX HTML copied from ChatGPT (reads the TeX annotation).
const texOf = (e) => { const a = e.querySelector('annotation[encoding="application/x-tex"]'); return a ? { latex: a.textContent } : false; };
const Math = Node.create({
  name: 'math', group: 'inline', inline: true, atom: true,
  addAttributes() { return { latex: { default: '' } }; },
  parseHTML() {
    return [
      { tag: 'span[data-latex]', getAttrs: (e) => ({ latex: e.getAttribute('data-latex') }) },
      { tag: 'span.katex-display', getAttrs: texOf },
      { tag: 'span.katex', getAttrs: texOf },
    ];
  },
  renderHTML({ node }) { return ['span', { 'data-latex': node.attrs.latex }, '$' + node.attrs.latex + '$']; },
  addNodeView() {
    return ({ node }) => {
      const dom = document.createElement('span');
      dom.setAttribute('data-latex', node.attrs.latex);
      dom.contentEditable = 'false';
      try { katex.render(node.attrs.latex, dom, { throwOnError: false }); } catch (e) { dom.textContent = node.attrs.latex; }
      return { dom };
    };
  },
});

const FontSizeStyle = TextStyle.extend({
  addAttributes() {
    return { ...this.parent?.(), fontSize: { default: null, parseHTML: (e) => e.style.fontSize || null, renderHTML: (a) => (a.fontSize ? { style: 'font-size:' + a.fontSize } : {}) } };
  },
});

const send = (name, data) => window.flutter_inappwebview && window.flutter_inappwebview.callHandler(name, data);
const snapshot = () => JSON.stringify({ html: editor.getHTML(), json: JSON.stringify(editor.getJSON()) });
const insertImg = (src) => editor.chain().focus().setImage({ src }).run();

const editor = new Editor({
  element: document.getElementById('editor'),
  extensions: [
    StarterKit, Underline, FontSizeStyle, Color, Highlight.configure({ multicolor: true }),
    TextAlign.configure({ types: ['heading', 'paragraph'] }), Link.configure({ openOnClick: false }),
    Image.configure({ inline: false, allowBase64: true }),
    Table.configure({ resizable: true }), TableRow, TableHeader, TableCell, Math,
  ],
  editorProps: {
    handlePaste(view, event) { // images from the clipboard
      const f = [...(event.clipboardData?.files || [])].find((x) => x.type.startsWith('image/'));
      if (!f) return false;
      const r = new FileReader();
      r.onload = () => insertImg(r.result);
      r.readAsDataURL(f);
      return true;
    },
  },
  onUpdate: () => send('onChange', snapshot()),
});

const cmds = {
  bold: () => editor.chain().focus().toggleBold().run(),
  italic: () => editor.chain().focus().toggleItalic().run(),
  underline: () => editor.chain().focus().toggleUnderline().run(),
  h1: () => editor.chain().focus().toggleHeading({ level: 1 }).run(),
  h2: () => editor.chain().focus().toggleHeading({ level: 2 }).run(),
  h3: () => editor.chain().focus().toggleHeading({ level: 3 }).run(),
  bullet: () => editor.chain().focus().toggleBulletList().run(),
  ordered: () => editor.chain().focus().toggleOrderedList().run(),
  quote: () => editor.chain().focus().toggleBlockquote().run(),
  code: () => editor.chain().focus().toggleCodeBlock().run(),
  hr: () => editor.chain().focus().setHorizontalRule().run(),
  table: () => editor.chain().focus().insertTable({ rows: 3, cols: 3, withHeaderRow: true }).run(),
  addRow: () => editor.chain().focus().addRowAfter().run(),
  addCol: () => editor.chain().focus().addColumnAfter().run(),
  delTable: () => editor.chain().focus().deleteTable().run(),
  left: () => editor.chain().focus().setTextAlign('left').run(),
  center: () => editor.chain().focus().setTextAlign('center').run(),
  right: () => editor.chain().focus().setTextAlign('right').run(),
  undo: () => editor.chain().focus().undo().run(),
  redo: () => editor.chain().focus().redo().run(),
  color: (c) => editor.chain().focus().setColor(c).run(),
  highlight: (c) => editor.chain().focus().toggleHighlight({ color: c }).run(),
  fontSize: (s) => editor.chain().focus().setMark('textStyle', { fontSize: s }).run(),
  math: (l) => editor.chain().focus().insertContent({ type: 'math', attrs: { latex: l } }).run(),
  image: insertImg,
};

window.api = {
  setContent(s) { try { editor.commands.setContent(JSON.parse(s), false); } catch (e) { editor.commands.setContent(s, false); } },
  getAll: snapshot,
  run(name, arg) { return cmds[name] && cmds[name](arg); },
};
