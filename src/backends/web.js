/// <reference path="./web.d.ts" />

/**@typedef {BigInt} Id */

/**
 * @param {string} url
 * @returns {Promise<Uint8Array>}
 */
async function dvui_fetch(url) {
    let x = await fetch(url);
    let blob = await x.blob();
    //console.log("dvui_fetch: " + blob.size);
    return new Uint8Array(await blob.arrayBuffer());
}

/**
 * @param {string} accept Maps to the accept attribute of the file input element
 * @param {boolean} multiple
 * @returns {Promise<FileList>}
 */
async function dvui_open_file_picker(accept, multiple) {
    return new Promise((res, rej) => {
        const file_input = document.createElement("input");
        file_input.setAttribute("type", "file");
        file_input.setAttribute("accept", accept);
        if (multiple) {
            file_input.toggleAttribute("multiple", true);
        }
        file_input.oncancel = () => {
            console.trace("File picking cancelled");
            rej("canceled");
        };
        file_input.onchange = () => {
            if (file_input.files.length === 0) {
                console.error("File picker picked no files");
                file_input.oncancel();
            }
            if (!multiple && file_input.files.length > 1) {
                console.error("Picked multiple files in single file picker");
                rej("Too many files");
                return;
            }
            res(file_input.files);
        };
        file_input.click();
    });
}

const vertexShaderSource_webgl = `
    precision mediump float;

    attribute vec4 aVertexPosition;
    attribute vec4 aVertexColor;
    attribute vec2 aTextureCoord;

    uniform mat4 uMatrix;

    varying vec4 vColor;
    varying vec2 vTextureCoord;

    void main() {
      gl_Position = uMatrix * aVertexPosition;
      vColor = aVertexColor / 255.0;  // normalize u8 colors to 0-1
      vTextureCoord = aTextureCoord;
    }
`;

const vertexShaderSource_webgl2 = `# version 300 es

    precision mediump float;

    in vec4 aVertexPosition;
    in vec4 aVertexColor;
    in vec2 aTextureCoord;

    uniform mat4 uMatrix;

    out vec4 vColor;
    out vec2 vTextureCoord;

    void main() {
      gl_Position = uMatrix * aVertexPosition;
      vColor = aVertexColor / 255.0;  // normalize u8 colors to 0-1
      vTextureCoord = aTextureCoord;
    }
`;

const fragmentShaderSource_webgl = `
    precision mediump float;

    varying vec4 vColor;
    varying vec2 vTextureCoord;

    uniform sampler2D uSampler;
    uniform bool useTex;

    void main() {
        if (useTex) {
            gl_FragColor = texture2D(uSampler, vTextureCoord) * vColor;
        }
        else {
            gl_FragColor = vColor;
        }
    }
`;

const fragmentShaderSource_webgl2 = `# version 300 es

    precision mediump float;

    in vec4 vColor;
    in vec2 vTextureCoord;

    uniform sampler2D uSampler;
    uniform bool useTex;

    out vec4 fragColor;

    void main() {
        if (useTex) {
            fragColor = texture(uSampler, vTextureCoord) * vColor;
        }
        else {
            fragColor = vColor;
        }
    }
`;

/**
 * @param {string | HTMLCanvasElement} canvas - A canvas element or string id of one
 * @param {DVUI.WasmArg} wasmRef - The url to the wasm file, to be used in `fetch`
 * @returns {Promise<Dvui>}
 */
export function dvui(canvas, wasmRef) {
    const dvui = new Dvui();
    const wasmPromise = typeof wasmRef === "string"
        ? WebAssembly.instantiateStreaming(fetch(wasmRef), { dvui: dvui.imports })
        : Promise.resolve(wasmRef);
    return wasmPromise.then((result) => {
        dvui.setInstance(result.instance);
        dvui.setCanvas(canvas);
        dvui.run();
        return dvui;
    });
}

const utf8decoder = new TextDecoder();
const utf8encoder = new TextEncoder();

export class Dvui {
    /** @type {WebGL2RenderingContext | WebGLRenderingContext} */
    gl;
    gl_context_lost = false;

    /** @type {WebGLBuffer} */
    indexBuffer;
    /** @type {WebGLBuffer} */
    vertexBuffer;
    /** @type {WebGLProgram} */
    shaderProgram;
    /** @type {{ attribLocations: { vertexPosition: number;
            vertexColor: number;
            textureCoord: number;
        };
        uniformLocations: {
            matrix: WebGLUniformLocation | null;
            uSampler: WebGLUniformLocation | null;
            useTex: WebGLUniformLocation | null;
        };
    }} */
    programInfo;
    /** @type {Map<number, [WebGLTexture, number, number, number]>} */
    // texture, width, height, interp
    textures = new Map();
    newTextureId = 1;

    /** @returns {[WebGLTexture, number, number, number] | null} */
    textureEntry(id) {
        if (id === 0) return null;
        return this.textures.get(id) ?? null;
    }
    using_fb = false;
    /** @type {WebGLFramebuffer | null} */
    frame_buffer = null;
    /** @type {[number, number]} */
    renderTargetSize = [0, 0];

    renderRequested = false;
    renderTimeoutId = 0;

    /** @type {WebAssembly.ModuleImports} */
    imports;

    /** @type {WebAssembly.Instance} */
    instance;
    stopped = false;
    console_string = "";
    /** @type {HTMLInputElement} */
    hidden_input;
    hidden_input_scroll = false;
    hidden_input_debug = false;
    /**
     * list of tuple (touch identifier, initial index)
     * @type {number[]} */
    touches = [];
    /** The lowest deltaX/Y seen, used to determine the delta for touchpads
     *
     * The first number is x and second is y
     * @type {[number, number]} */
    scroll_lowest = [99999, 99999];
    /** The lowest deltaX/Y seen in this batch (resets if none in 1s).  Used to
     * determine if we think a touchpad is being used and also as the delta for
     * mouse wheels.
     *
     * The first number is x and second is y
     * @type {[number, number]} */
    scroll_lowest_batch = [99999, 99999];
    scroll_last_ms = Date.now();
    /**
     * x y w h of on screen keyboard editing position, or empty if none
     *
     * @type {[number, number, number, number] | []} */
    textInputRect = [];

    // Used for file uploads. Only valid for one frame
    filesCacheModified = false;
    /** @type {Map<Id, FileList>} */
    filesCache = new Map();

    fetchCache = new Map();

    //let par = document.createElement("p");
    //document.body.prepend(par);

    get webgl2() {
        return this.gl instanceof WebGL2RenderingContext;
    }

    // OSK: This does 2 things:
    // * on desktop it's needed for us to get text events (not just char down/up)
    // * on touch it's needed to show the on screen keyboard
    // * also position any IME window
    oskCheck(force = false) {
        if (!force && (document.activeElement !== this.gl.canvas) && (document.activeElement !== this.hidden_input)) {
            // our canvas might be a part of a larger page, only focus/scroll
            // if the user is interacting with us
            return;
        }

        if (this.textInputRect.length == 0) {
            this.hidden_input_scroll = false;
            if (document.activeElement !== this.gl.canvas) {
                this.gl.canvas.focus({ preventScroll: true });
            }
            return;
        }

        // force is needed on iOS after the keyboard has been dismissed and the
        // user touches the text entry again to get it back
        if (force || (document.activeElement !== this.hidden_input)) {
            const rect = this.gl.canvas.getBoundingClientRect();
            const left = window.scrollX + rect.left + this.textInputRect[0];
            const top = window.scrollY + rect.top + this.textInputRect[1];
            // limit the width and height to prevent overflow
            const width = Math.max(
                0,
                Math.min(
                    this.textInputRect[2],
                    this.gl.canvas.clientWidth - left,
                ),
            );
            const height = Math.max(
                0,
                Math.min(
                    this.textInputRect[3],
                    this.gl.canvas.clientHeight - top,
                ),
            );
            if (!this.hidden_input_debug) {
                this.hidden_input.style.left = left + "px";
                this.hidden_input.style.top = top + "px";
                this.hidden_input.style.width = width + "px";
                this.hidden_input.style.height = height + "px";
            }
            this.hidden_input.focus();
            //par.textContent = hidden_input.style.left + " " + hidden_input.style.top + " " + hidden_input.style.width + " " + hidden_input.style.height;
        }

        // try to detect if the on-screen-keyboard was shown after hidden_input
        // was focused and we need to scroll
        if (document.activeElement === this.hidden_input) {
            if ((window.innerHeight - window.visualViewport.height) < 50) {
                this.hidden_input_scroll = true;
            }

            if (this.hidden_input_scroll && ((window.innerHeight - window.visualViewport.height) > 150)) {
                this.hidden_input_scroll = false;
                // on-screen-keyboard was shown? (see "resize" event handlers)
                //console.log("on-screen-keyboard shown -> hidden_input.scrollIntoView()");
                this.hidden_input.scrollIntoView({block: "center"});
            }
        }
    }

    touchIndex(pointerId) {
        let idx = this.touches.findIndex((e) => e === pointerId);
        if (idx < 0) {
            idx = this.touches.findIndex((e) => e === null);
            this.touches[idx] = pointerId;
        }

        if (idx < 0) {
            idx = this.touches.length;
            this.touches.push(pointerId);
        }

        return idx;
    }

    /**
     * @param {DVUI.AllocatorFunction} allocFn 
     * @param {number} len 
     * @returns {[pointer: number, slice: Uint8Array]}
     */
    genericAlloc(allocFn, len) {
        const pointer = allocFn(len);
        const slice = new Uint8Array(
            this.instance.exports.memory.buffer,
            pointer,
            len
        );

        return [pointer, slice];
    }

    /**
     * @param {DVUI.AllocatorFunction} allocFn 
     * @param {ArrayLike<number>} bytes 
     * @returns {number} pointer
     */
    allocBuffer(allocFn, bytes) {
        const [pointer, slice] = this.genericAlloc(allocFn, bytes.length);
        slice.set(bytes);
        return pointer;
    }

    /**
     * @param {DVUI.AllocatorFunction} allocFn 
     * @param {ArrayLike<number>} bytes 
     * @param {number} sentinel 
     * @returns {number} pointer
     */
    allocBufferZ(allocFn, bytes, sentinel = 0) {
        const [pointer, slice] = this.genericAlloc(allocFn, bytes.length + 1);
        slice.set(bytes);
        slice[bytes.length] = sentinel;
        return pointer;
    }

    /**
     * @param {DVUI.AllocatorFunction} allocFn 
     * @param {string} string 
     * @returns 
     */
    allocString(allocFn, string) {
        const buffer = utf8encoder.encode(string);
        return this.allocBuffer(allocFn, buffer);
    };

    /**
     * @param {DVUI.AllocatorFunction} allocFn 
     * @param {string} string 
     * @param {number} sentinel 
     * @returns {number} pointer
     */
    allocStringZ(allocFn, string, sentinel) {
        const buffer = utf8encoder.encode(string);
        return this.allocBufferZ(allocFn, buffer, sentinel);
    };

    /**
     * @param {number} ptr 
     * @param {number} length 
     * @returns {string}
     */
    stringFromPointer(ptr, length) {
        return utf8decoder.decode(this.bytesFromPointer(ptr, length));
    }

    /**
     * @param {number} ptr 
     * @param {number} length 
     * @returns {Uint8Array}
     */
    bytesFromPointer(ptr, length) {
        return new Uint8Array(this.instance.exports.memory.buffer, ptr, length)
    }

    constructor() {
        // last input was a touch (see wasm_clipboardPasteRequest)
        this.lastInputTouch = false;
        this.hidden_input = document.createElement("input");
        this.hidden_input.setAttribute("autocapitalize", "none");
        if (this.hidden_input_debug) {
            this.hidden_input.style.width = "100%";
            this.hidden_input.style.height = "30px";
        } else {
            this.hidden_input.style.position = "absolute";
            this.hidden_input.style.left = 0;
            this.hidden_input.style.top = 0;
            this.hidden_input.style.opacity = 0;
            this.hidden_input.style.zIndex = -1;
        }
        // remove extra size so input doesn't cause overflow
        this.hidden_input.style.padding = 0;
        this.hidden_input.style.border = 0;
        this.hidden_input.style.margin = 0;
        document.body.prepend(this.hidden_input);

        this.imports = {
            wasm_url: () => {
                return this.allocStringZ(this.instance.exports.arena_u8, window.location.href);
            },
            wasm_title: (ptr, len) => {
                document.title = this.stringFromPointer(ptr, len);
            },
            wasm_about_webgl2: () => {
                if (this.webgl2) {
                    return 1;
                } else {
                    return 0;
                }
            },
            wasm_panic: (ptr, len) => {
                this.stop();
                const msg = this.stringFromPointer(ptr, len);
                console.error("PANIC:", msg);
                alert(msg);
            },
            wasm_console_drain: (ptr, len) => {
                this.console_string += this.stringFromPointer(ptr, len);
            },
            wasm_console_flush: (level) => {
                switch (level) {
                    case 9:
                        console.error(this.console_string);
                        break;
                    case 7:
                        console.warn(this.console_string);
                        break;
                    case 5:
                        console.info(this.console_string);
                        break;
                    case 3:
                        console.debug(this.console_string);
                        break;
                    default:
                        console.log(this.console_string);
                        break;
                }
                this.console_string = "";
            },
            wasm_now: () => {
                return performance.now();
            },
            wasm_date: () => {
                return Date.now();
            },
            wasm_sleep: (ms) => {
                const end = Date.now() + ms;
                while (Date.now() < end) {
                    // block because the point is to limit the framerate
                }
            },
            wasm_refresh: () => {
                this.requestRender();
            },
            wasm_pixel_width: () => {
                return this.gl.drawingBufferWidth;
            },
            wasm_pixel_height: () => {
                return this.gl.drawingBufferHeight;
            },
            wasm_frame_buffer: () => {
                if (this.using_fb) {
                    return 1;
                } else {
                    return 0;
                }
            },
            wasm_canvas_width: () => {
                return this.gl.canvas.clientWidth;
            },
            wasm_canvas_height: () => {
                return this.gl.canvas.clientHeight;
            },
            wasm_textureCreate: (pixels, width, height, interp, wrap_u, wrap_v) => {
                const pixelData = this.bytesFromPointer(pixels, width * height * 4);

                const texture = this.gl.createTexture();
                const id = this.newTextureId;
                //console.log("creating texture " + id);
                this.newTextureId += 1;
                this.textures.set(id, [texture, width, height, interp]);

                this.gl.bindTexture(this.gl.TEXTURE_2D, texture);

                this.gl.texImage2D(
                    this.gl.TEXTURE_2D,
                    0,
                    this.gl.RGBA,
                    width,
                    height,
                    0,
                    this.gl.RGBA,
                    this.gl.UNSIGNED_BYTE,
                    pixelData,
                );

                if (interp == 0) {
                    this.gl.texParameteri(
                        this.gl.TEXTURE_2D,
                        this.gl.TEXTURE_MIN_FILTER,
                        this.gl.NEAREST,
                    );
                    this.gl.texParameteri(
                        this.gl.TEXTURE_2D,
                        this.gl.TEXTURE_MAG_FILTER,
                        this.gl.NEAREST,
                    );
                } else {
                    // mipmaps currently break BlurBackdrop
                    //if (this.webgl2) {
                    //    this.gl.generateMipmap(this.gl.TEXTURE_2D);
                    //}

                    this.gl.texParameteri(
                        this.gl.TEXTURE_2D,
                        this.gl.TEXTURE_MIN_FILTER,
                        this.gl.LINEAR,
                        //this.gl.LINEAR_MIPMAP_LINEAR,
                    );
                    this.gl.texParameteri(
                        this.gl.TEXTURE_2D,
                        this.gl.TEXTURE_MAG_FILTER,
                        this.gl.LINEAR,
                    );
                }
                if (wrap_u === 1) {
                    this.gl.texParameteri( this.gl.TEXTURE_2D, this.gl.TEXTURE_WRAP_S, this.gl.REPEAT);
                } else {
                    this.gl.texParameteri( this.gl.TEXTURE_2D, this.gl.TEXTURE_WRAP_S, this.gl.CLAMP_TO_EDGE);
                }
                if (wrap_v === 1) {
                    this.gl.texParameteri( this.gl.TEXTURE_2D, this.gl.TEXTURE_WRAP_T, this.gl.REPEAT);
                } else {
                    this.gl.texParameteri( this.gl.TEXTURE_2D, this.gl.TEXTURE_WRAP_T, this.gl.CLAMP_TO_EDGE);
                }

                this.gl.bindTexture(this.gl.TEXTURE_2D, null);

                return id;
            },
            // Replace every pixel of a texture made by wasm_textureCreate. Returns 0 for an
            // unknown texture. No mipmaps to regenerate: textures sample NEAREST/LINEAR.
            wasm_textureUpdate: (id, pixels) => {
                const entry = this.textureEntry(id);
                if (entry === null) {
                    console.warn(
                        `wasm_textureUpdate: missing texture id ${id}`,
                    );
                    return 0;
                }
                const [texture, width, height, interp] = entry;
                this.gl.bindTexture(this.gl.TEXTURE_2D, texture);
                this.gl.texSubImage2D(
                    this.gl.TEXTURE_2D, 0, 0, 0, width, height,
                    this.gl.RGBA, this.gl.UNSIGNED_BYTE,
                    this.bytesFromPointer(pixels, width * height * 4),
                );
                // mipmaps currently break BlurBackdrop
                //if (this.webgl2 && (interp == 1)) {
                    //this.gl.generateMipmap(this.gl.TEXTURE_2D);
                //}
                this.gl.bindTexture(this.gl.TEXTURE_2D, null);
                return 1;
            },
            // Replace the x,y,w,h rect of a texture made by wasm_textureCreate. `pixels` is the
            // whole texture's buffer (see dvui.Backend.textureUpdateSubRect); only the rect is
            // uploaded. Returns 0 for an unknown texture.
            wasm_textureUpdateSubRect: (id, pixels, x, y, w, h) => {
                const entry = this.textureEntry(id);
                if (entry === null) {
                    console.warn(
                        `wasm_textureUpdateSubRect: missing texture id ${id}`,
                    );
                    return 0;
                }
                const [texture, width, height, interp] = entry;
                if (w === 0 || h === 0) return 1;
                const full = this.bytesFromPointer(pixels, width * height * 4);
                this.gl.bindTexture(this.gl.TEXTURE_2D, texture);
                if (this.webgl2) {
                    // Read the rect in place out of the full buffer.
                    this.gl.pixelStorei(this.gl.UNPACK_ROW_LENGTH, width);
                    this.gl.pixelStorei(this.gl.UNPACK_SKIP_PIXELS, x);
                    this.gl.pixelStorei(this.gl.UNPACK_SKIP_ROWS, y);
                    this.gl.texSubImage2D(
                        this.gl.TEXTURE_2D, 0, x, y, w, h,
                        this.gl.RGBA, this.gl.UNSIGNED_BYTE, full,
                    );
                    this.gl.pixelStorei(this.gl.UNPACK_ROW_LENGTH, 0);
                    this.gl.pixelStorei(this.gl.UNPACK_SKIP_PIXELS, 0);
                    this.gl.pixelStorei(this.gl.UNPACK_SKIP_ROWS, 0);

                    // mipmaps currently break BlurBackdrop
                    //if (this.webgl2 && (interp == 1)) {
                        //this.gl.generateMipmap(this.gl.TEXTURE_2D);
                    //}
                } else {
                    // WebGL1 has no unpack row length: copy the rect's rows out tightly.
                    const rect = new Uint8Array(w * h * 4);
                    for (let row = 0; row < h; row += 1) {
                        const start = ((y + row) * width + x) * 4;
                        rect.set(full.subarray(start, start + w * 4), row * w * 4);
                    }
                    this.gl.texSubImage2D(
                        this.gl.TEXTURE_2D, 0, x, y, w, h,
                        this.gl.RGBA, this.gl.UNSIGNED_BYTE, rect,
                    );
                }
                this.gl.bindTexture(this.gl.TEXTURE_2D, null);
                return 1;
            },
            wasm_textureCreateTarget: (width, height, interp, wrap_u, wrap_v) => {
                const texture = this.gl.createTexture();
                const id = this.newTextureId;
                //console.log("creating texture " + id);
                this.newTextureId += 1;
                this.textures.set(id, [texture, width, height, interp]);

                this.gl.bindTexture(this.gl.TEXTURE_2D, texture);

                this.gl.texImage2D(
                    this.gl.TEXTURE_2D,
                    0,
                    this.gl.RGBA,
                    width,
                    height,
                    0,
                    this.gl.RGBA,
                    this.gl.UNSIGNED_BYTE,
                    null,
                );

                if (interp == 0) {
                    this.gl.texParameteri(
                        this.gl.TEXTURE_2D,
                        this.gl.TEXTURE_MIN_FILTER,
                        this.gl.NEAREST,
                    );
                    this.gl.texParameteri(
                        this.gl.TEXTURE_2D,
                        this.gl.TEXTURE_MAG_FILTER,
                        this.gl.NEAREST,
                    );
                } else {
                    // mipmaps currently break BlurBackdrop
                    //if (this.webgl2) {
                        //this.gl.generateMipmap(this.gl.TEXTURE_2D);
                    //}

                    this.gl.texParameteri(
                        this.gl.TEXTURE_2D,
                        this.gl.TEXTURE_MIN_FILTER,
                        this.gl.LINEAR,
                        //this.gl.LINEAR_MIPMAP_LINEAR,
                    );
                    this.gl.texParameteri(
                        this.gl.TEXTURE_2D,
                        this.gl.TEXTURE_MAG_FILTER,
                        this.gl.LINEAR,
                    );
                }
                if (wrap_u === 1) {
                    this.gl.texParameteri( this.gl.TEXTURE_2D, this.gl.TEXTURE_WRAP_S, this.gl.REPEAT);
                } else {
                    this.gl.texParameteri( this.gl.TEXTURE_2D, this.gl.TEXTURE_WRAP_S, this.gl.CLAMP_TO_EDGE);
                }
                if (wrap_v === 1) {
                    this.gl.texParameteri( this.gl.TEXTURE_2D, this.gl.TEXTURE_WRAP_T, this.gl.REPEAT);
                } else {
                    this.gl.texParameteri( this.gl.TEXTURE_2D, this.gl.TEXTURE_WRAP_T, this.gl.CLAMP_TO_EDGE);
                }

                this.gl.bindTexture(this.gl.TEXTURE_2D, null);

                this.imports.wasm_textureClearTarget(id);

                return id;
            },
            wasm_textureClearTarget: (textureId) => {
                this.imports.wasm_renderTarget(textureId);
                this.gl.clearColor(0.0, 0.0, 0.0, 0.0); // fully transparent
                this.gl.clear(this.gl.COLOR_BUFFER_BIT);
                this.imports.wasm_renderTarget(0);
            },
            wasm_textureRead: (textureId, pixels_out, width, height) => {
                //console.log("textureRead " + textureId);
                const entry = this.textureEntry(textureId);
                if (entry === null) {
                    console.warn(
                        `wasm_textureRead: missing texture id ${textureId}`,
                    );
                    return;
                }
                const texture = entry[0];

                this.gl.bindFramebuffer(
                    this.gl.FRAMEBUFFER,
                    this.frame_buffer,
                );
                this.gl.framebufferTexture2D(
                    this.gl.FRAMEBUFFER,
                    this.gl.COLOR_ATTACHMENT0,
                    this.gl.TEXTURE_2D,
                    texture,
                    0,
                );

                var dest = this.bytesFromPointer(pixels_out, width * height * 4);
                this.gl.readPixels(
                    0,
                    0,
                    width,
                    height,
                    this.gl.RGBA,
                    this.gl.UNSIGNED_BYTE,
                    dest,
                    0,
                );

                this.gl.bindFramebuffer(this.gl.FRAMEBUFFER, null);
            },
            wasm_renderTarget: (id) => {
                //console.log("renderTarget " + id);
                if (id === 0) {
                    this.using_fb = false;
                    this.gl.bindFramebuffer(this.gl.FRAMEBUFFER, null);
                    this.renderTargetSize = [
                        this.gl.drawingBufferWidth,
                        this.gl.drawingBufferHeight,
                    ];
                    this.gl.viewport(
                        0,
                        0,
                        this.renderTargetSize[0],
                        this.renderTargetSize[1],
                    );
                    this.gl.scissor(
                        0,
                        0,
                        this.renderTargetSize[0],
                        this.renderTargetSize[1],
                    );
                } else {
                    this.using_fb = true;
                    this.gl.bindFramebuffer(
                        this.gl.FRAMEBUFFER,
                        this.frame_buffer,
                    );

                    const rt = this.textureEntry(id);
                    if (rt === null) {
                        console.warn(
                            `wasm_renderTarget: missing texture id ${id}`,
                        );
                        this.using_fb = false;
                        this.gl.bindFramebuffer(this.gl.FRAMEBUFFER, null);
                        this.renderTargetSize = [
                            this.gl.drawingBufferWidth,
                            this.gl.drawingBufferHeight,
                        ];
                    } else {
                        this.gl.framebufferTexture2D(
                            this.gl.FRAMEBUFFER,
                            this.gl.COLOR_ATTACHMENT0,
                            this.gl.TEXTURE_2D,
                            rt[0],
                            0,
                        );
                        this.renderTargetSize = [rt[1], rt[2]];
                    }
                    this.gl.viewport(
                        0,
                        0,
                        this.renderTargetSize[0],
                        this.renderTargetSize[1],
                    );
                    this.gl.scissor(
                        0,
                        0,
                        this.renderTargetSize[0],
                        this.renderTargetSize[1],
                    );
                }
            },
            wasm_textureDestroy: (id) => {
                //console.log("deleting texture " + id);
                const entry = this.textureEntry(id);
                if (entry === null) return;
                if (!this.gl.isTexture(entry[0])) return;
                this.textures.delete(id);
                this.gl.deleteTexture(entry[0]);
            },
            wasm_textureLost: (id) => {
                const entry = this.textureEntry(id);
                if (entry === null) return 1;
                if (this.gl.isTexture(entry[0])) return 0;
                return 1;
            },
            wasm_renderGeometry: (
                textureId,
                index_ptr,
                index_len,
                vertex_ptr,
                vertex_len,
                sizeof_vertex,
                offset_pos,
                offset_col,
                offset_uv,
                clip,
                x,
                y,
                w,
                h,
            ) => {
                //console.log("drawClippedTriangles " + textureId + " sizeof " + sizeof_vertex + " pos " + offset_pos + " col " + offset_col + " uv " + offset_uv);

                //let old_scissor;
                if (clip === 1) {
                    // just calling getParameter here is quite slow (5-10 ms per frame according to chrome)
                    //old_scissor = gl.getParameter(gl.SCISSOR_BOX);
                    this.gl.scissor(x, y, w, h);
                }

                this.gl.bindBuffer(
                    this.gl.ELEMENT_ARRAY_BUFFER,
                    this.indexBuffer,
                );
                const indices = new Uint16Array(
                    this.instance.exports.memory.buffer,
                    index_ptr,
                    index_len / 2,
                );
                this.gl.bufferData(
                    this.gl.ELEMENT_ARRAY_BUFFER,
                    indices,
                    this.gl.DYNAMIC_DRAW,
                );

                this.gl.bindBuffer(this.gl.ARRAY_BUFFER, this.vertexBuffer);
                const vertexes = this.bytesFromPointer(vertex_ptr, vertex_len)
                this.gl.bufferData(
                    this.gl.ARRAY_BUFFER,
                    vertexes,
                    this.gl.DYNAMIC_DRAW,
                );

                let matrix = new Float32Array(16);
                matrix[0] = 2.0 / this.renderTargetSize[0];
                matrix[1] = 0.0;
                matrix[2] = 0.0;
                matrix[3] = 0.0;
                matrix[4] = 0.0;
                if (this.using_fb) {
                    matrix[5] = 2.0 / this.renderTargetSize[1];
                } else {
                    matrix[5] = -2.0 / this.renderTargetSize[1];
                }
                matrix[6] = 0.0;
                matrix[7] = 0.0;
                matrix[8] = 0.0;
                matrix[9] = 0.0;
                matrix[10] = 1.0;
                matrix[11] = 0.0;
                matrix[12] = -1.0;
                if (this.using_fb) {
                    matrix[13] = -1.0;
                } else {
                    matrix[13] = 1.0;
                }
                matrix[14] = 0.0;
                matrix[15] = 1.0;

                // vertex
                this.gl.bindBuffer(this.gl.ARRAY_BUFFER, this.vertexBuffer);
                this.gl.vertexAttribPointer(
                    this.programInfo.attribLocations.vertexPosition,
                    2, // num components
                    this.gl.FLOAT,
                    false, // don't normalize
                    sizeof_vertex, // stride
                    offset_pos, // offset
                );
                this.gl.enableVertexAttribArray(
                    this.programInfo.attribLocations.vertexPosition,
                );

                // color
                this.gl.bindBuffer(this.gl.ARRAY_BUFFER, this.vertexBuffer);
                this.gl.vertexAttribPointer(
                    this.programInfo.attribLocations.vertexColor,
                    4, // num components
                    this.gl.UNSIGNED_BYTE,
                    false, // don't normalize
                    sizeof_vertex, // stride
                    offset_col, // offset
                );
                this.gl.enableVertexAttribArray(
                    this.programInfo.attribLocations.vertexColor,
                );

                // texture
                this.gl.bindBuffer(this.gl.ARRAY_BUFFER, this.vertexBuffer);
                this.gl.vertexAttribPointer(
                    this.programInfo.attribLocations.textureCoord,
                    2, // num components
                    this.gl.FLOAT,
                    false, // don't normalize
                    sizeof_vertex, // stride
                    offset_uv, // offset
                );
                this.gl.enableVertexAttribArray(
                    this.programInfo.attribLocations.textureCoord,
                );

                // Tell WebGL to use our program when drawing
                this.gl.useProgram(this.shaderProgram);

                // Set the shader uniforms
                this.gl.uniformMatrix4fv(
                    this.programInfo.uniformLocations.matrix,
                    false,
                    matrix,
                );

                var used_tex = false;
                if (textureId != 0) {
                    const tex = this.textureEntry(textureId);
                    if (tex === null) {
                        console.error(`dvui: missing texture id ${textureId}`);
                    } else if (!this.gl.isTexture(tex[0])) {
                        // dvui already logged an error and substituted magenta
                        //console.error(`dvui: lost texture id ${textureId}, see Texture.lost`);
                    } else {
                        used_tex = true;
                        this.gl.activeTexture(this.gl.TEXTURE0);
                        this.gl.bindTexture(this.gl.TEXTURE_2D, tex[0]);
                        this.gl.uniform1i(
                            this.programInfo.uniformLocations.useTex,
                            1,
                        );
                    }
                }

                if (!used_tex) {
                    this.gl.bindTexture(this.gl.TEXTURE_2D, null);
                    this.gl.uniform1i(
                        this.programInfo.uniformLocations.useTex,
                        0,
                    );
                }

                this.gl.uniform1i(
                    this.programInfo.uniformLocations.uSampler,
                    0,
                );

                //console.log("drawElements " + textureId);
                this.gl.drawElements(
                    this.gl.TRIANGLES,
                    indices.length,
                    this.gl.UNSIGNED_SHORT,
                    0,
                );

                if (clip === 1) {
                    //gl.scissor(old_scissor[0], old_scissor[1], old_scissor[2], old_scissor[3]);
                    this.gl.scissor(
                        0,
                        0,
                        this.renderTargetSize[0],
                        this.renderTargetSize[1],
                    );
                }
            },
            wasm_cursor: (name_ptr, name_len) => {
                const cursor_name = this.stringFromPointer(name_ptr, name_len);
                this.gl.canvas.style.cursor = cursor_name;
            },
            wasm_text_input: (x, y, w, h) => {
                if (w > 0 && h > 0) {
                    this.textInputRect = [x, y, w, h];
                } else {
                    this.textInputRect = [];
                }
            },
            wasm_open_url: (ptr, len, new_win) => {
                const url = this.stringFromPointer(ptr, len);

                if (new_win) {
                    window.open(url);
                } else {
                    window.location.href = url;
                }
            },
            wasm_preferred_color_scheme: () => {
                if (
                    window.matchMedia("(prefers-color-scheme: dark)").matches
                ) {
                    return 1;
                }
                if (
                    window.matchMedia("(prefers-color-scheme: light)").matches
                ) {
                    return 2;
                }
                return 0;
            },
            wasm_prefers_reduced_motion: () => {
                if (
                    window.matchMedia("(prefers-reduced-motion: no-preference)").matches
                ) {
                    return 0;
                }
                if (
                    window.matchMedia("(prefers-reduced-motion: reduce)").matches
                ) {
                    return 1;
                }
                return 0;
            },
            wasm_download_data: (
                name_ptr,
                name_len,
                data_ptr,
                data_len,
            ) => {
                const name = this.stringFromPointer(name_ptr, name_len);
                const data = this.bytesFromPointer(data_ptr, data_len);
                const blob = new Blob([data], { type: "application/octet-stream" });
                const fileURL = URL.createObjectURL(blob);
                const dl = document.createElement("a");
                dl.href = fileURL;
                dl.download = name;
                dl.click();
                dl.remove();
                URL.revokeObjectURL(fileURL);
            },
            wasm_open_file_picker: (id, accept_ptr, accept_len, multiple) => {
                const accept = this.stringFromPointer(accept_ptr, accept_len);
                // console.log("Open picker", accept_ptr, accept_len, accept, multiple);
                dvui_open_file_picker(accept, multiple).then((filelist) => {
                    let files = [];
                    let data = [];
                    for (let i = 0; i < filelist.length; i++) {
                        const file = filelist.item(i);
                        files.push(file);
                        data.push(file.arrayBuffer());
                    }
                    Promise.all(data).then((data) => {
                        this.filesCacheModified = true;
                        this.filesCache.set(id, { files, data });
                        this.requestRender();
                    });
                }).catch(() => {
                    console.debug(
                        "Filepicker canceled: This is currently not detectable from within dvui",
                    );
                    this.requestRender();
                });
            },
            wasm_get_file_size: (id, file_index) => {
                const cached = this.filesCache.get(id);
                if (!cached || cached.files.length <= file_index) return;
                const size = cached.files[file_index].size;
                return size;
            },
            wasm_get_file_name: (id, file_index) => {
                const cached = this.filesCache.get(id);
                if (!cached || cached.files.length <= file_index) return;

                return this.allocStringZ(this.instance.exports.arena_u8, cached.files[file_index].name);
            },
            wasm_read_file_data: (id, file_index, data_ptr) => {
                const cached = this.filesCache.get(id);
                if (!cached || cached.files.length <= file_index) return;
                var dest = new Uint8Array(
                    this.instance.exports.memory.buffer,
                    data_ptr,
                );
                dest.set(new Uint8Array(cached.data[file_index]));
            },
            wasm_get_number_of_files_available: (id) => {
                const cached = this.filesCache.get(id);
                if (!cached) return 0;
                return cached.files.length;
            },
            // Paste after touch input (touch popup menu): read the clipboard
            // and deliver it as text input. A keyboard paste is delivered by
            // the browser's own paste through the hidden_input.
            wasm_clipboardPasteRequest: () => {
                if (!navigator.clipboard || !navigator.clipboard.readText) {
                    console.error("clipboardPasteRequest error: no clipboard (must connect over https or localhost)");
                    return;
                }
                navigator.clipboard.readText().then((text) => {
                    if (this.stopped || !text) return;
                    const str = utf8encoder.encode(text);
                    const ptr = this.allocBuffer(this.instance.exports.arena_u8, str);
                    this.instance.exports.add_event(7, ptr, str.length, 0, 0);
                    this.requestRender();
                }).catch(() => {});
            },
            wasm_clipboardTextSet: (ptr, len) => {
                if (len == 0) {
                    return;
                }

                const msg = this.stringFromPointer(ptr, len)
                if (navigator.clipboard) {
                    navigator.clipboard.writeText(msg);
                } else {
                    this.hidden_input.value = msg;
                    this.hidden_input.focus();
                    this.hidden_input.select();
                    document.execCommand("copy");
                    this.hidden_input.value = "";
                }
            },
            wasm_fetch: (id, url_ptr, url_len, body_ptr, body_len) => {
                const url = this.stringFromPointer(url_ptr, url_len);
                const body = this.stringFromPointer(body_ptr, body_len);

                // TODO: if a fetch was already in flight for this id, need to cancel it

                var f = null;
                if (body.length === 0) {
                    f = fetch(url, {method: "GET"});
                    //console.log("Fetch GET", url);
                } else {
                    f = fetch(url, {method: "POST", body: body});
                    //console.log("Fetch POST", url, body);
                }
                this.fetchCache.set(id, [false, -1, null]); // negative means in-flight
                f.catch(error => {
                    console.error("Fetch error:", error);
                    this.fetchCache.set(id, [false, 1, null]); // fetch failed
                    return Promise.reject();
                }).then((resp) => {
                    if (!resp.ok) {
                        //console.log("fetch failed: " + resp.status);
                        this.fetchCache.set(id, [false, resp.status, null]); // fetch failed
                        return Promise.resolve();
                    }

                    this.fetchCache.set(id, [false, -resp.status, null]); // fetch succeeded, waiting for body
                    //console.log("fetchCache for " + id + " has response code: " + resp.status);
                    return resp.blob();
                })
                .then((blob) => blob.arrayBuffer())
                .then((buffer) => {
                    let data = new Uint8Array(buffer);
                    const cached = this.fetchCache.get(id);
                    this.fetchCache.set(id, [false, -cached[1], data]);
                    //console.log("fetchCache for " + id + " has data length: " + data.length);
                    this.requestRender();
                }).catch(error => {
                    this.fetchCache.set(id, [false, 2, null]); // fetch failed
                });
            },
            wasm_fetch_status: (id) => {
                const cached = this.fetchCache.get(id);
                if (!cached) return 0; // 0 means we didn't know of a fetch with this id
                if (cached[1] >= 0) {
                    // mark for deletion, zig code has seen it
                    this.fetchCache.set(id, [true, cached[1], cached[2]]);
                }
                return cached[1];
            },
            wasm_fetch_body_size: (id) => {
                const cached = this.fetchCache.get(id);
                if (!cached) return 0;
                return cached[2].length;
            },
            wasm_fetch_body: (id, data_ptr) => {
                const cached = this.fetchCache.get(id);
                if (!cached) return;
                var dest = new Uint8Array(
                    this.instance.exports.memory.buffer,
                    data_ptr,
                );
                dest.set(new Uint8Array(cached[2]));
            },
            wasm_add_noto_font: () => {
                dvui_fetch("NotoSansKR-Regular.ttf").then((bytes) => {
                    //console.log("bytes len " + bytes.length);
                    const ptr = this.allocBuffer(this.instance.exports.gpa_u8, bytes)
                    this.instance.exports.new_font(
                        ptr,
                        bytes.length,
                    );
                });
            },
        };
    }

    setInstance(instance) {
        this.instance = instance;
    }

    setCanvas(canvasSelectorOrCanvasElement) {
        /** @type {HTMLCanvasElement | null} */
        const canvas =
            canvasSelectorOrCanvasElement instanceof HTMLCanvasElement
                ? canvasSelectorOrCanvasElement
                : document.querySelector(canvasSelectorOrCanvasElement);

        if (!canvas) {
            alert("Could not find canvas element.");
            return;
        }

        if (!canvas.style.width || !canvas.style.height) {
            // Needed so that the canvas element can scale and report its size correctly.
            // Absolute and relative length are both valid. Setting both to 100% is
            // probably what you want.
            console.error(
                "Canvas element does not have defined width and height inline styles",
            );
        }

        // We do our own edge fades with triangles. If we leave antialias on
        // then you can get a faint brightness on the edge of a filled square.
        // Right on the edge you get the blended combination of both triangles
        // that share that edge.
        // It's not easy to notice, but to reproduce:
        // * turn antialias on
        // * use the builtin Adwaita Dark theme
        // * put a small filled (.background = true) box in a larger filled box
        // * screenshot it
        // * the edge of the small box will be brighter than the fill color
        this.gl = canvas.getContext("webgl2", { alpha: true, antialias: false });
        if (this.gl === null) {
            this.gl = canvas.getContext("webgl", { alpha: true, antialias: false });
        }

        if (this.gl === null) {
            alert("Unable to initialize WebGL.");
            return;
        }

        this.gl_context_lost = false;

        if (!this.webgl2) {
            const ext = this.gl.getExtension("OES_element_index_uint");
            if (ext === null) {
                alert("WebGL doesn't support OES_element_index_uint.");
                return;
            }
        }
        this.frame_buffer = this.gl.createFramebuffer();

        const vertexShader = this.gl.createShader(this.gl.VERTEX_SHADER);
        if (this.webgl2) {
            this.gl.shaderSource(vertexShader, vertexShaderSource_webgl2);
        } else {
            this.gl.shaderSource(vertexShader, vertexShaderSource_webgl);
        }
        this.gl.compileShader(vertexShader);
        if (!this.gl.getShaderParameter(vertexShader, this.gl.COMPILE_STATUS)) {
            alert(
                `Error compiling vertex shader: ${this.gl.getShaderInfoLog(vertexShader)
                }`,
            );
            this.gl.deleteShader(vertexShader);
            return null;
        }

        const fragmentShader = this.gl.createShader(this.gl.FRAGMENT_SHADER);
        if (this.webgl2) {
            this.gl.shaderSource(fragmentShader, fragmentShaderSource_webgl2);
        } else {
            this.gl.shaderSource(fragmentShader, fragmentShaderSource_webgl);
        }
        this.gl.compileShader(fragmentShader);
        if (
            !this.gl.getShaderParameter(fragmentShader, this.gl.COMPILE_STATUS)
        ) {
            alert(
                `Error compiling fragment shader: ${this.gl.getShaderInfoLog(fragmentShader)
                }`,
            );
            this.gl.deleteShader(fragmentShader);
            return null;
        }

        this.shaderProgram = this.gl.createProgram();
        this.gl.attachShader(this.shaderProgram, vertexShader);
        this.gl.attachShader(this.shaderProgram, fragmentShader);
        this.gl.linkProgram(this.shaderProgram);

        if (
            !this.gl.getProgramParameter(
                this.shaderProgram,
                this.gl.LINK_STATUS,
            )
        ) {
            alert(
                `Error initializing shader program: ${this.gl.getProgramInfoLog(this.shaderProgram)
                }`,
            );
            return null;
        }

        this.programInfo = {
            attribLocations: {
                vertexPosition: this.gl.getAttribLocation(
                    this.shaderProgram,
                    "aVertexPosition",
                ),
                vertexColor: this.gl.getAttribLocation(
                    this.shaderProgram,
                    "aVertexColor",
                ),
                textureCoord: this.gl.getAttribLocation(
                    this.shaderProgram,
                    "aTextureCoord",
                ),
            },
            uniformLocations: {
                matrix: this.gl.getUniformLocation(
                    this.shaderProgram,
                    "uMatrix",
                ),
                uSampler: this.gl.getUniformLocation(
                    this.shaderProgram,
                    "uSampler",
                ),
                useTex: this.gl.getUniformLocation(
                    this.shaderProgram,
                    "useTex",
                ),
            },
        };

        this.indexBuffer = this.gl.createBuffer();
        this.vertexBuffer = this.gl.createBuffer();

        this.gl.enable(this.gl.BLEND);
        this.gl.blendFunc(this.gl.ONE, this.gl.ONE_MINUS_SRC_ALPHA);
        this.gl.enable(this.gl.SCISSOR_TEST);
        this.gl.scissor(
            0,
            0,
            this.gl.canvas.clientWidth,
            this.gl.canvas.clientHeight,
        );
    }

    init() {
        let dvui_init_return = 0;
        let str = utf8encoder.encode(navigator.platform);
        if (str.length > 0) {
            const ptr = this.allocBuffer(this.instance.exports.gpa_u8, str);
            dvui_init_return = this.instance.exports.dvui_init(
                ptr,
                str.length,
            );
            this.instance.exports.gpa_free(ptr, str.length);
        } else {
            dvui_init_return = this.instance.exports.dvui_init(
                0,
                0,
            );
        }

        if (dvui_init_return != 0) {
            throw new Error("ERROR: dvui_init returned " + dvui_init_return);
        }
    }

    requestRender() {
        if (this.stopped) return;

        if (this.renderTimeoutId > 0) {
            // we got called before the timeout happened
            clearTimeout(this.renderTimeoutId);
            this.renderTimeoutId = 0;
        }

        if (!this.renderRequested) {
            // multiple events could call requestRender multiple times, and
            // we only want a single requestAnimationFrame to happen before
            // each call to dvui_update
            this.renderRequested = true;
            requestAnimationFrame(this.render.bind(this));
        }
    }

    // For debugging.  Turns off dvui rendering (zig code stops running).
    stop() {
        if (this.renderTimeoutId > 0) {
            clearTimeout(this.renderTimeoutId);
            this.renderTimeoutId = 0;
        }

        this.renderRequested = false;
        this.stopped = true;
    }

    // For debugging.  Turn back on dvui rendering (zig code starts running).
    restart() {
        if (!this.stopped) {
            console.log("dvui.restart() called when not stopped");
        }

        this.stopped = false;
        this.requestRender();
    }

    render() {
        if (this.stopped) return;

        this.renderRequested = false;

        if (this.gl_context_lost) {
            //console.log("gl context lost, restoring");
            this.setCanvas(this.gl.canvas);
        }

        // if the canvas changed size, adjust the backing buffer
        const w = this.gl.canvas.clientWidth;
        const h = this.gl.canvas.clientHeight;
        const scale = window.devicePixelRatio;
        //console.log("wxh " + w + "x" + h + " scale " + scale);
        this.gl.canvas.width = Math.round(w * scale);
        this.gl.canvas.height = Math.round(h * scale);
        this.renderTargetSize = [
            this.gl.drawingBufferWidth,
            this.gl.drawingBufferHeight,
        ];
        this.gl.viewport(
            0,
            0,
            this.gl.drawingBufferWidth,
            this.gl.drawingBufferHeight,
        );
        this.gl.scissor(
            0,
            0,
            this.gl.drawingBufferWidth,
            this.gl.drawingBufferHeight,
        );

        this.gl.clearColor(0.0, 0.0, 0.0, 1.0); // Clear to black, fully opaque
        this.gl.clear(this.gl.COLOR_BUFFER_BIT);

        let millis_to_wait = this.instance.exports.dvui_update();

        // OSK: This oskCheck is for desktop to get text events.
        this.oskCheck();

        if (!this.filesCacheModified) {
            // Only clear if we didn't add anything this frame. Async could add items after they were requested
            // in the frame, so keep if for two frames
            this.filesCache.clear();
        }
        this.filesCacheModified = false;

        this.fetchCache.forEach((val, key) => {
            //console.log("fetchCache " + key + " " + val[1]);
            // val[1] < 0 means fetch is still in flight
            if (val[1] >= 0) {
                if (val[0]) {
                    this.fetchCache.delete(key);
                } else {
                    this.fetchCache.set(key, [true, val[1], val[2]]);
                }
            }
        });

        if (millis_to_wait < 0) {
            this.stop();
        } else if (millis_to_wait == 0) {
            this.requestRender();
        } else if (millis_to_wait > 0) {
            this.renderTimeoutId = setTimeout(
                function() {
                    this.renderTimeoutId = 0;
                    this.requestRender();
                }.bind(this),
                millis_to_wait,
            );
        }
    }

    run() {
        if (!this.instance) {
            throw new Error(
                "Missing wasm instance, did you forget to call `setInstance`?",
            );
        }
        if (!this.gl) {
            throw new Error(
                "Missing rendering context, did you forget to call `setCanvas`?",
            );
        }
        this.init();

        // event listeners
        this.gl.canvas.addEventListener("contextmenu", (ev) => {
            ev.preventDefault();
        });
        window.addEventListener("resize", (ev) => {
            this.requestRender();
        });
        window.visualViewport.addEventListener("resize", (ev) => {
            // OSK: this is to make sure we run a frame when the
            // on-screen-keyboard shows, so that we can scroll to the
            // hidden_input if needed
            this.requestRender();
        });
        if (this.gl.canvas instanceof HTMLCanvasElement) {
            const resizeObserver = new ResizeObserver(() => {
                this.requestRender();
            });
            resizeObserver.observe(this.gl.canvas);
        }
        this.gl.canvas.addEventListener("mousemove", (ev) => {
            if (this.stopped) return;
            let rect = this.gl.canvas.getBoundingClientRect();
            let x = (ev.clientX - rect.left) / (rect.right - rect.left) *
                this.gl.drawingBufferWidth;
            let y = (ev.clientY - rect.top) / (rect.bottom - rect.top) *
                this.gl.drawingBufferHeight;
            this.instance.exports.add_event(1, 0, 0, x, y);
            this.requestRender();
        });
        this.gl.canvas.addEventListener("mousedown", (ev) => {
            if (this.stopped) return;
            this.oskCheck(true); // OSK: ensure that the user can get the canvas or hidden input focused
            this.instance.exports.add_event(2, ev.button, 0, 0, 0);
            this.requestRender();
        });
        this.gl.canvas.addEventListener("mouseup", (ev) => {
            if (this.stopped) return;
            this.instance.exports.add_event(3, ev.button, 0, 0, 0);
            this.requestRender();
        });
        this.gl.canvas.addEventListener("wheel", (ev) => {
            if (this.stopped) return;
            ev.preventDefault();

            // If we haven't gotten a wheel event in a second, reset our first
            // because the user might have switched between mouse and touchpad.
            if ((Date.now() - this.scroll_last_ms) > 1000) {
                this.scroll_lowest_batch = [99999, 99999];
            }
            this.scroll_last_ms = Date.now();

            const touchpad_adj = 0.025;

            if (ev.deltaX != 0) {
                this.scroll_lowest[0] = Math.min(
                    Math.abs(ev.deltaX),
                    this.scroll_lowest[0],
                );
                this.scroll_lowest_batch[0] = Math.min(
                    Math.abs(ev.deltaX),
                    this.scroll_lowest_batch[0],
                );
                var ticks = -ev.deltaX;
                var trackpad = 0;
                if (ev.deltaMode !== 0) {
                    // only mouse wheels produce non-pixel deltas, so this is definitive without
                    // needing the magnitude heuristic.
                    ticks /= this.scroll_lowest_batch[0];
                } else if ((this.scroll_lowest_batch[0] >= 100) || // most wheels
                    (this.scroll_lowest_batch[0] === 16) || // mac firefox
                    (this.scroll_lowest_batch[0] === 9) || // mac firefox holding shift
                    (this.scroll_lowest_batch[0] === 40) || // mac safari/chrome holding shift
                    (this.scroll_lowest_batch[0] === 4.000244140625)) { // mac safari/chrome
                    // assume this is a mouse wheel
                    ticks /= this.scroll_lowest_batch[0];
                    if (this.scroll_lowest_batch[0] === 4.000244140625) {
                        ticks *= touchpad_adj; // mac safari/chrome scale wheel like touchpad
                    }
                    //console.log("wheelX -deltaX " + -ev.deltaX + " ticks " + ticks);
                } else {
                    // assume touchpad
                    trackpad = 1;
                    ticks = ticks / this.scroll_lowest[0] * touchpad_adj;
                    //console.log("touchpadX -deltaX " + -ev.deltaX + " ticks " + ticks);
                }
                this.instance.exports.add_event(
                    4,
                    0,
                    trackpad,
                    ticks,
                    0,
                );
            }
            if (ev.deltaY != 0) {
                //console.log("deltaMode: " + ev.deltaMode + " deltaY: " + ev.deltaY);
                this.scroll_lowest[1] = Math.min(
                    Math.abs(ev.deltaY),
                    this.scroll_lowest[1],
                );
                this.scroll_lowest_batch[1] = Math.min(
                    Math.abs(ev.deltaY),
                    this.scroll_lowest_batch[1],
                );
                var ticks = -ev.deltaY;
                var trackpad = 0;
                if (ev.deltaMode !== 0) {
                    // only mouse wheels produce non-pixel deltas
                    ticks /= this.scroll_lowest_batch[1];
                } else if ((this.scroll_lowest_batch[1] >= 100) || // most wheels
                    (this.scroll_lowest_batch[1] === 16) || // mac firefox
                    (this.scroll_lowest_batch[1] === 4.000244140625)) { // mac safari/chrome
                    // assume this is a mouse wheel
                    ticks /= this.scroll_lowest_batch[1];
                    if (this.scroll_lowest_batch[1] === 4.000244140625) {
                        ticks *= touchpad_adj; // mac safari/chrome scale wheel like touchpad
                    }
                    //console.log("wheelY -deltaY " + -ev.deltaY + " ticks " + ticks);
                } else {
                    // assume touchpad
                    trackpad = 1;
                    ticks = ticks / this.scroll_lowest[1] * touchpad_adj;
                    //console.log("touchpadY -deltaY " + -ev.deltaY + " ticks " + ticks);
                }
                this.instance.exports.add_event(
                    4,
                    1,
                    trackpad,
                    ticks,
                    0,
                );
            }
            this.requestRender();
        });

        let keydown = (ev) => {
            if (this.stopped) return;
            this.lastInputTouch = false;
            if (ev.key == "Tab") {

                // In most browsers we don't even see a control-tab, the
                // browser uses it to switch tabs.  But Vivaldi sends it to us
                // first, so bail (before preventDefault) so that Vivaldi
                // switches tabs and we don't do anything.
                if (ev.ctrlKey) return;

                // stop tab from tabbing away from the canvas
                ev.preventDefault();
            }

            let str = utf8encoder.encode(ev.key);
            if (str.length > 0) {
                const ptr = this.allocBuffer(this.instance.exports.arena_u8, str)
                this.instance.exports.add_event(
                    5,
                    ptr,
                    str.length,
                    ev.repeat,
                    (ev.metaKey << 3) + (ev.altKey << 2) +
                    (ev.ctrlKey << 1) + (ev.shiftKey << 0),
                );
                this.requestRender();
                this.hidden_input.value = this.hidden_input.value.slice(-100); // keep working text short
            }
        };
        this.gl.canvas.addEventListener("keydown", keydown.bind(this));
        this.hidden_input.addEventListener("keydown", keydown.bind(this));

        let keyup = (ev) => {
            if (this.stopped) return;
            const str = utf8encoder.encode(ev.key);
            const ptr = this.allocBuffer(this.instance.exports.arena_u8, str);
            this.instance.exports.add_event(
                6,
                ptr,
                str.length,
                0,
                (ev.metaKey << 3) + (ev.altKey << 2) + (ev.ctrlKey << 1) +
                (ev.shiftKey << 0),
            );
            this.requestRender();
        };
        this.gl.canvas.addEventListener("keyup", keyup.bind(this));
        this.hidden_input.addEventListener("keyup", keyup.bind(this));

        this.hidden_input.addEventListener("paste", (ev) => {
            ev.preventDefault();
        });

        this.hidden_input.addEventListener("beforeinput", (ev) => {
            if (this.stopped) return;

            // don't preventDefault - the text in hidden_input is what phone
            // keyboards use for corrections, but slice to keep it short

            if (ev.inputType === "insertText" && ev.data && !ev.isComposing) {
                // normal key presses, swipe input, pasted text
                const str = utf8encoder.encode(ev.data);
                const ptr = this.allocBuffer(this.instance.exports.arena_u8, str);
                this.instance.exports.add_event(
                    7,
                    ptr,
                    str.length,
                    0,
                    0,
                );
                this.requestRender();
                return;
            }

            if (ev.inputType === "deleteContentBackward") {
                // phone keyboard corrections do this, and it depends on the
                // contents of our hidden_input
                const start = this.hidden_input.selectionStart;
                const end = this.hidden_input.selectionEnd;

                for (let i = 0; i < end - start; i++) {
                    const str = utf8encoder.encode("Backspace");
                    const ptr = this.allocBuffer(this.instance.exports.arena_u8, str)
                    this.instance.exports.add_event( 5, ptr, str.length, 0, 0);
                }
                this.requestRender();
            }

            this.hidden_input.value = this.hidden_input.value.slice(-100); // keep working text short
        });

        this.hidden_input.addEventListener("compositionend", (ev) => {
            if (this.stopped) return;

            // IME composition finished
            // TODO: investigate how to show/replace partial-composition text
            if (ev.data) {
                const str = utf8encoder.encode(ev.data);
                const ptr = this.allocBuffer(this.instance.exports.arena_u8, str);
                this.instance.exports.add_event(
                    7,
                    ptr,
                    str.length,
                    0,
                    0,
                );
                this.requestRender();
            }

            this.hidden_input.value = this.hidden_input.value.slice(-100); // keep working text short
        });

        this.gl.canvas.addEventListener("touchstart", (ev) => {
            if (this.stopped) return;
            ev.preventDefault();
            let rect = this.gl.canvas.getBoundingClientRect();
            for (let i = 0; i < ev.changedTouches.length; i++) {
                let touch = ev.changedTouches[i];
                let x = (touch.clientX - rect.left) /
                    (rect.right - rect.left);
                let y = (touch.clientY - rect.top) /
                    (rect.bottom - rect.top);
                let tidx = this.touchIndex(touch.identifier);
                this.instance.exports.add_event(
                    8,
                    tidx,
                    0,
                    x,
                    y,
                );

                if (i === 0) {
                    // OSK: Browsers require this to happen inside an event
                    // handler.  Recent iOS browsers require it to be in
                    // touchstart to show the keyboard.

                    // We don't know if the touch was over a text entry or not,
                    // so we assume it is, and the oskCheck inside render()
                    // will focus the canvas if we didn't hit a text entry.
                    this.textInputRect = [touch.clientX - rect.left, touch.clientY - rect.top, 10, 10];
                    this.oskCheck(true);
                }
            }
            this.requestRender();

            // disconnect from previous editing, otherwise phone keyboards
            // might add a space at the beginning of the next text input
            this.hidden_input.value = "";
        });
        this.gl.canvas.addEventListener("touchend", (ev) => {
            if (this.stopped) return;
            ev.preventDefault();
            let rect = this.gl.canvas.getBoundingClientRect();
            for (let i = 0; i < ev.changedTouches.length; i++) {
                let touch = ev.changedTouches[i];
                let x = (touch.clientX - rect.left) /
                    (rect.right - rect.left);
                let y = (touch.clientY - rect.top) /
                    (rect.bottom - rect.top);
                let tidx = this.touchIndex(touch.identifier);
                this.instance.exports.add_event(
                    9,
                    tidx,
                    0,
                    x,
                    y,
                );
                this.touches[tidx] = null;
            }
            this.requestRender();
        });
        this.gl.canvas.addEventListener("touchmove", (ev) => {
            if (this.stopped) return;
            ev.preventDefault();
            let rect = this.gl.canvas.getBoundingClientRect();
            for (let i = 0; i < ev.changedTouches.length; i++) {
                let touch = ev.changedTouches[i];
                let x = (touch.clientX - rect.left) /
                    (rect.right - rect.left);
                let y = (touch.clientY - rect.top) /
                    (rect.bottom - rect.top);
                let tidx = this.touchIndex(touch.identifier);
                this.instance.exports.add_event(
                    10,
                    tidx,
                    0,
                    x,
                    y,
                );
            }
            this.requestRender();
        });

        this.gl.canvas.addEventListener("webglcontextlost", (ev) => {
            console.log("dvui webglcontextlost");
            this.gl_context_lost = true;
            ev.preventDefault();

            // Here is test code to lose and restore a context:
            //
            // const canvas = document.querySelector('canvas');
            // const gl = canvas.getContext('webgl2');
            // const ext = gl.getExtension('WEBGL_lose_context');
            // if (ext) {
            //     ext.loseContext();
            //
            //     setTimeout(() => {
            //         ext.restoreContext();
            //     }, 1000);
            // }
        });

        document.addEventListener("visibilitychange", () => {
            if (document.hidden) {
                //console.log("visibilitychange hidden -> dvui.stop()");
                this.stop();
            } else {
                //console.log("visibilitychange !hidden -> dvui.restart()");
                this.restart();
            }
        });

        // start the first update
        this.requestRender();
    }
}
